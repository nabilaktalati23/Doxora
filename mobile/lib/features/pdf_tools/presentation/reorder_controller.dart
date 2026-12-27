import 'dart:async';
import 'dart:io';

import 'package:document_app/features/documents/domain/document.dart';
import 'package:document_app/features/export/domain/export_name.dart';
import 'package:document_app/features/pdf_tools/domain/device_resources.dart';
import 'package:document_app/features/pdf_tools/domain/merge_limits.dart';
import 'package:document_app/features/pdf_tools/domain/pdf_signature_detector.dart';
import 'package:document_app/features/pdf_tools/domain/rotate_limits.dart';
import 'package:document_app/features/pdf_tools/presentation/rotate_controller.dart';
import 'package:document_app/features/pdf_viewer/domain/pdf_opener.dart';
import 'package:material_ui/material_ui.dart';

/// The pages of a reordering before it runs: the order they are in, the moves
/// that can be undone, the name of the new file and whether the phone has what
/// the file needs (the check the tool makes again, so the screen can say why
/// Save is off before it is pressed).
///
/// It is [RotateController] for another change: the file is opened here and
/// read for a digital signature; when Save is pressed the open document is
/// handed to the tool ([takeSource]), which makes the new file from its pages
/// and lets it go; afterwards [resume] gives back the document the tool did not
/// use or opens the file again. The order the person chose survives that. The
/// phases and the reasons for a block are those of [RotateController]
/// ([RotateBlock.noChange] here means no page was moved).
///
/// **A protected file is not opened:** the new file cannot keep its protection
/// and it is never made without it silently, so the controller stops at once
/// ([isProtected], phase [RotatePhase.failed]) and asks for no password.
///
/// Nothing here writes a file.
class ReorderController extends ChangeNotifier {
  ReorderController({
    required this.document,
    required this.file,
    required this.opener,
    required this.resources,
    required this.resourcePath,
    required this.signatures,
  }) : _name = ExportName.suggest('${document.title} - Reordered');

  /// Whether [document] can be reordered: a PDF that has a file.
  static bool isReorderable(Document document) =>
      document.kind == DocumentKind.pdf && !document.isScanWithoutPdf;

  /// The most steps of history the person can go back.
  static const int maxHistory = 100;

  final Document document;
  final File file;
  final PdfOpener opener;
  final DeviceResources resources;

  /// A path on the volume of the library, for the free space.
  final String resourcePath;
  final PdfSignatureDetector signatures;

  RotatePhase _phase = RotatePhase.opening;
  OpenedPdf? _pdf;
  PdfOpenErrorCode? _failure;
  int _attempt = 0;
  bool? _signed;
  List<int> _order = const [];
  final List<List<int>> _undo = [];
  final List<List<int>> _redo = [];
  String _name;
  MergeResourceVerdict? _verdict;
  bool _resourcesFailed = false;
  bool _checking = false;
  int _check = 0;
  bool _disposed = false;

  RotatePhase get phase => _phase;

  /// The open document the pages are drawn from, while [phase] is ready.
  OpenedPdf? get pdf => _pdf;
  PdfOpenErrorCode? get failure => _failure;

  /// The file is protected, so it cannot be reordered.
  bool get isProtected =>
      _phase == RotatePhase.failed &&
      (_failure == PdfOpenErrorCode.passwordRequired ||
          _failure == PdfOpenErrorCode.wrongPassword);

  int get pageCount => _order.length;

  /// Whether the file carries a digital signature; null until it was read.
  bool? get signed => _signed;

  String get name => _name;
  String get title => ExportName.clean(_name);
  ExportNameProblem? get nameProblem => ExportName.problemOf(_name);
  MergeResourceVerdict? get verdict => _verdict;

  /// For each place of the new file, the number (1-based) of the page of the
  /// source that goes there: what the tool gets.
  List<int> get order => List.unmodifiable(_order);

  /// How many pages are not where they started.
  int get changedCount {
    var count = 0;
    for (var i = 0; i < _order.length; i++) {
      if (_order[i] != i + 1) count++;
    }
    return count;
  }

  bool get canUndo => _undo.isNotEmpty;
  bool get canRedo => _redo.isNotEmpty;

  RotateBlock get block {
    if (_phase != RotatePhase.ready || _signed == null) {
      return RotateBlock.notReady;
    }
    if (changedCount == 0) return RotateBlock.noChange;
    if (nameProblem != null) return RotateBlock.badName;
    if (_checking) return RotateBlock.checking;
    if (_resourcesFailed) return RotateBlock.resourcesUnknown;
    final verdict = _verdict;
    if (verdict == null) return RotateBlock.checking;
    return switch (verdict.kind) {
      MergeResourceVerdictKind.ok => RotateBlock.none,
      MergeResourceVerdictKind.notEnoughSpace => RotateBlock.notEnoughSpace,
      MergeResourceVerdictKind.notEnoughMemory => RotateBlock.notEnoughMemory,
    };
  }

  bool get canSave => block == RotateBlock.none;

  // Opening.

  Future<void> open() => _open();

  /// Opens the file again after a failure.
  Future<void> retry() {
    if (_phase != RotatePhase.failed) return Future.value();
    return _open();
  }

  Future<void> _open() async {
    final attempt = ++_attempt;
    _phase = RotatePhase.opening;
    _failure = null;
    _notify();
    final OpenedPdf opened;
    try {
      opened = await opener.open(file.path);
    } on PdfOpenException catch (e) {
      if (_disposed || attempt != _attempt) return;
      _failure = e.code;
      _phase = RotatePhase.failed;
      _notify();
      return;
    } catch (_) {
      if (_disposed || attempt != _attempt) return;
      _failure = PdfOpenErrorCode.damaged;
      _phase = RotatePhase.failed;
      _notify();
      return;
    }
    if (_disposed || attempt != _attempt) {
      opened.dispose();
      return;
    }
    // A file read for the first time sets up the pages; the same file opened
    // again (after a run that was cancelled) keeps what the person chose.
    if (_order.length != opened.pageCount) {
      _order = [for (var i = 1; i <= opened.pageCount; i++) i];
      _undo.clear();
      _redo.clear();
    }
    _pdf = opened;
    if (_signed == null) {
      try {
        _signed = await signatures.isSigned(file);
      } catch (_) {
        opened.dispose();
        if (_disposed || attempt != _attempt) return;
        _pdf = null;
        _failure = PdfOpenErrorCode.unreadable;
        _phase = RotatePhase.failed;
        _notify();
        return;
      }
      if (_disposed || attempt != _attempt) {
        opened.dispose();
        return;
      }
    }
    _phase = RotatePhase.ready;
    _notify();
    unawaited(refreshResources());
  }

  // Handing the document to the tool.

  /// The tool takes the open document: the screen stops drawing from it.
  OpenedPdf? takeSource() {
    final taken = _pdf;
    _pdf = null;
    _phase = RotatePhase.inUse;
    _notify();
    return taken;
  }

  /// The run is over without a result to show: the person is back at the pages.
  /// [back] is the document the tool did not use; without one the file is
  /// opened again.
  Future<void> resume(OpenedPdf? back) {
    if (_phase != RotatePhase.inUse) {
      back?.dispose();
      return Future.value();
    }
    if (back != null) {
      _pdf = back;
      _phase = RotatePhase.ready;
      _notify();
      unawaited(refreshResources());
      return Future.value();
    }
    return _open();
  }

  // The pages.

  /// Moves the page at place [from] to place [to] (0-based, the place it has
  /// once it has been taken out of the list: the indexes of
  /// `ReorderableListView.onReorderItem`).
  void move(int from, int to) {
    if (from < 0 || from >= _order.length) return;
    if (to < 0 || to >= _order.length || to == from) return;
    _remember();
    final next = List.of(_order);
    next.insert(to, next.removeAt(from));
    _order = next;
    notifyListeners();
  }

  void moveUp(int index) => move(index, index - 1);

  void moveDown(int index) => move(index, index + 1);

  /// Puts every page back where it was (a step that can itself be undone).
  void reset() {
    if (changedCount == 0) return;
    _remember();
    _order = [for (var i = 1; i <= _order.length; i++) i];
    notifyListeners();
  }

  void undo() {
    if (_undo.isEmpty) return;
    _redo.add(_order);
    _order = _undo.removeLast();
    notifyListeners();
  }

  void redo() {
    if (_redo.isEmpty) return;
    _undo.add(_order);
    _order = _redo.removeLast();
    notifyListeners();
  }

  void _remember() {
    _undo.add(_order);
    if (_undo.length > maxHistory) _undo.removeAt(0);
    _redo.clear();
  }

  // The name.

  /// The person typed a name: it is theirs from now on.
  void setName(String value) {
    _name = value;
    _notify();
  }

  // The resources.

  /// Reads the free space and the memory again and judges the file.
  Future<void> refreshResources() async {
    final run = ++_check;
    _checking = true;
    _notify();
    try {
      final snapshot = await resources.read(resourcePath);
      if (run != _check) return;
      // A new document is written whole, signed or not.
      _verdict = RotateResourceCheck.evaluate(document.sizeBytes, snapshot);
      _resourcesFailed = false;
    } catch (_) {
      if (run != _check) return;
      _verdict = null;
      _resourcesFailed = true;
    }
    _checking = false;
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _pdf?.dispose();
    _pdf = null;
    super.dispose();
  }
}
