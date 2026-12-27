import 'dart:async';
import 'dart:io';

import 'package:document_app/features/documents/domain/document.dart';
import 'package:document_app/features/export/domain/export_name.dart';
import 'package:document_app/features/pdf_tools/domain/device_resources.dart';
import 'package:document_app/features/pdf_tools/domain/merge_limits.dart';
import 'package:document_app/features/pdf_tools/domain/pdf_signature_detector.dart';
import 'package:document_app/features/pdf_tools/domain/rotate_limits.dart';
import 'package:document_app/features/pdf_viewer/domain/pdf_opener.dart';
import 'package:material_ui/material_ui.dart';

/// Where the file of a rotation is.
enum RotatePhase {
  /// Being opened (and read for a signature).
  opening,

  /// Protected: waiting for the password.
  needsPassword,

  /// Open: the pages are shown and can be turned.
  ready,

  /// Handed to the tool, which is turning and saving it.
  inUse,

  /// Could not be opened.
  failed,
}

/// Why Rotate is off.
enum RotateBlock {
  /// Nothing: Rotate can be pressed.
  none,

  /// The file is not open yet, or is still being read for a signature.
  notReady,

  /// No page is turned.
  noChange,

  /// The name cannot be used.
  badName,

  /// The free space and the memory are being read.
  checking,

  /// Not enough free space for this file.
  notEnoughSpace,

  /// Not enough available memory for this file.
  notEnoughMemory,

  /// The phone could not be asked what it has.
  resourcesUnknown,
}

/// The pages of a rotation before it runs: which are selected, how far each is
/// turned, the choices that can be undone, the name of the new file and whether
/// the phone has what the file needs (the check the tool makes again, so the
/// screen can say why Rotate is off before it is pressed).
///
/// The file is opened here (the password is given to [submitPassword] and kept
/// nowhere) and read for a digital signature. When Rotate is pressed the open
/// document is handed to the tool ([takeSource]), which turns the pages in it
/// and lets it go; afterwards [resume] gives back the document the tool did not
/// use or opens the file again. The turns the person chose survive that.
///
/// Nothing here writes a file.
class RotateController extends ChangeNotifier {
  RotateController({
    required this.document,
    required this.file,
    required this.opener,
    required this.resources,
    required this.resourcePath,
    required this.signatures,
  }) : _name = ExportName.suggest('${document.title} - Rotated');

  /// Whether [document] can be rotated: a PDF that has a file.
  static bool isRotatable(Document document) =>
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
  bool _wrongPassword = false;
  bool _gaveUp = false;
  int _attempt = 0;
  bool? _signed;
  List<int> _spin = const [];
  final Set<int> _selected = {};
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

  /// The last password was not the right one.
  bool get wrongPassword => _wrongPassword;

  /// The person closed the password question without answering.
  bool get gaveUp => _gaveUp;

  int get pageCount => _spin.length;

  /// Whether the file carries a digital signature; null until it was read.
  bool? get signed => _signed;

  String get name => _name;
  String get title => ExportName.clean(_name);
  ExportNameProblem? get nameProblem => ExportName.problemOf(_name);
  MergeResourceVerdict? get verdict => _verdict;

  /// The pages the person selected (1-based numbers).
  Set<int> get selected => Set.unmodifiable(_selected);
  bool isSelected(int page) => _selected.contains(page);
  bool get allSelected => pageCount > 0 && _selected.length == pageCount;

  /// How many quarter turns clockwise each page has been given, counted without
  /// limit (turning right and then left goes back), for a drawing that spins.
  List<int> get spin => List.unmodifiable(_spin);

  /// The turn of each page, 0 to 3 quarter turns clockwise: what the tool gets.
  List<int> get quarterTurns => [for (final s in _spin) s & 3];

  /// How many pages end up turned.
  int get changedCount => _spin.where((s) => s & 3 != 0).length;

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

  bool get canRotate => block == RotateBlock.none;

  // Opening.

  Future<void> open() => _open(null);

  /// Opens the file again after a failure.
  Future<void> retry() {
    if (_phase != RotatePhase.failed) return Future.value();
    return _open(null);
  }

  /// The person typed the password: it opens the file and is kept nowhere.
  Future<void> submitPassword(String password) {
    if (_phase != RotatePhase.needsPassword) return Future.value();
    return _open(password);
  }

  void cancelPassword() {
    if (_phase != RotatePhase.needsPassword) return;
    _gaveUp = true;
    _notify();
  }

  /// Asks for the password again after the person gave up.
  void askPasswordAgain() {
    if (_phase != RotatePhase.needsPassword || !_gaveUp) return;
    _gaveUp = false;
    _notify();
  }

  Future<void> _open(String? password) async {
    final attempt = ++_attempt;
    _phase = RotatePhase.opening;
    _failure = null;
    _gaveUp = false;
    _notify();
    final OpenedPdf opened;
    try {
      opened = await opener.open(file.path, password: password);
    } on PdfOpenException catch (e) {
      if (_disposed || attempt != _attempt) return;
      switch (e.code) {
        case PdfOpenErrorCode.passwordRequired:
          _wrongPassword = false;
          _phase = RotatePhase.needsPassword;
        case PdfOpenErrorCode.wrongPassword:
          _wrongPassword = true;
          _phase = RotatePhase.needsPassword;
        case PdfOpenErrorCode.damaged || PdfOpenErrorCode.unreadable:
          _failure = e.code;
          _phase = RotatePhase.failed;
      }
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
    if (_spin.length != opened.pageCount) {
      _spin = List.filled(opened.pageCount, 0);
      _selected.clear();
      _undo.clear();
      _redo.clear();
    }
    _wrongPassword = false;
    _pdf = opened;
    final known = _signed;
    if (known == null) {
      try {
        _signed = await signatures.isSigned(file);
      } catch (_) {
        if (_disposed || attempt != _attempt) {
          opened.dispose();
          return;
        }
        opened.dispose();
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
  /// opened again (a protected one asks for its password again).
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
    return _open(null);
  }

  // The pages.

  void toggle(int page) {
    if (!_valid(page)) return;
    if (!_selected.remove(page)) _selected.add(page);
    _notify();
  }

  void selectAll() {
    _selected
      ..clear()
      ..addAll([for (var i = 1; i <= pageCount; i++) i]);
    _notify();
  }

  void clearSelection() {
    if (_selected.isEmpty) return;
    _selected.clear();
    _notify();
  }

  /// Turns the selected pages by [quarters] quarter turns (1 right, -1 left).
  void turnSelected(int quarters) => _turn(_selected.toList(), quarters);

  /// Turns one page, selected or not.
  void turnPage(int page, int quarters) => _turn([page], quarters);

  void _turn(List<int> pages, int quarters) {
    final valid = [
      for (final page in pages)
        if (_valid(page)) page,
    ];
    if (valid.isEmpty || quarters == 0) return;
    _remember();
    final next = List.of(_spin);
    for (final page in valid) {
      next[page - 1] += quarters;
    }
    _spin = next;
    _changed();
  }

  /// Puts every page back as it was (a step that can itself be undone).
  void reset() {
    if (_spin.every((s) => s == 0)) return;
    _remember();
    _spin = List.filled(pageCount, 0);
    _changed();
  }

  void undo() {
    if (_undo.isEmpty) return;
    _redo.add(_spin);
    _spin = _undo.removeLast();
    _changed();
  }

  void redo() {
    if (_redo.isEmpty) return;
    _undo.add(_spin);
    _spin = _redo.removeLast();
    _changed();
  }

  void _remember() {
    _undo.add(_spin);
    if (_undo.length > maxHistory) _undo.removeAt(0);
    _redo.clear();
  }

  bool _valid(int page) => page >= 1 && page <= pageCount;

  void _changed() {
    notifyListeners();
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
      _verdict = RotateResourceCheck.evaluate(
        document.sizeBytes,
        snapshot,
        signed: _signed ?? false,
      );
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
