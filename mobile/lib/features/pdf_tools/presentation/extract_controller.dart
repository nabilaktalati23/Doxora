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

/// What the new file is made of.
enum ExtractMode {
  /// The chosen pages.
  extract,

  /// Every page but the chosen ones.
  delete,
}

/// What is wrong with the pages chosen, if anything.
enum ExtractSelection {
  /// The choice can be made into a file.
  ok,

  /// Nothing is chosen.
  none,

  /// Every page is chosen: Extract would copy the whole file, Delete would leave
  /// nothing.
  all,
}

/// The pages of an extraction or a deletion before it runs: which are chosen
/// (each choice can be undone and redone), whether the new file is made of them
/// or of the others, the name of the new file and whether the phone has what
/// the file needs (the check the tool makes again, so the screen can say why
/// Save is off before it is pressed).
///
/// It is [ReorderController] for another change: the file is opened here and
/// read for a digital signature; when Save is pressed the open document is
/// handed to the tool ([takeSource]), which makes the new file from its pages
/// and lets it go; afterwards [resume] gives back the document the tool did not
/// use or opens the file again. The choice survives that. The phases and the
/// reasons for a block are those of [RotateController].
///
/// **A protected file is not opened:** the new file cannot keep its protection
/// and it is never made without it silently, so the controller stops at once
/// ([isProtected], phase [RotatePhase.failed]) and asks for no password.
///
/// Nothing here writes a file.
class ExtractController extends ChangeNotifier {
  ExtractController({
    required this.document,
    required this.file,
    required this.opener,
    required this.resources,
    required this.resourcePath,
    required this.signatures,
  }) : _name = ExportName.suggest('${document.title} - Extracted');

  /// Whether [document] can be used: a PDF that has a file.
  static bool isUsable(Document document) =>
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
  int _pageCount = 0;
  ExtractMode _mode = ExtractMode.extract;
  Set<int> _selected = {};
  final List<Set<int>> _undo = [];
  final List<Set<int>> _redo = [];
  String _name;
  bool _nameEdited = false;
  MergeResourceVerdict? _verdict;
  bool _resourcesFailed = false;
  bool _checking = false;
  int _check = 0;
  bool _disposed = false;

  RotatePhase get phase => _phase;

  /// The open document the pages are drawn from, while [phase] is ready.
  OpenedPdf? get pdf => _pdf;
  PdfOpenErrorCode? get failure => _failure;

  /// The file is protected, so it cannot be used.
  bool get isProtected =>
      _phase == RotatePhase.failed &&
      (_failure == PdfOpenErrorCode.passwordRequired ||
          _failure == PdfOpenErrorCode.wrongPassword);

  int get pageCount => _pageCount;

  /// Whether the file carries a digital signature; null until it was read.
  bool? get signed => _signed;

  ExtractMode get mode => _mode;
  String get name => _name;
  String get title => ExportName.clean(_name);
  ExportNameProblem? get nameProblem => ExportName.problemOf(_name);
  MergeResourceVerdict? get verdict => _verdict;

  /// The pages the person chose (1-based numbers).
  Set<int> get selected => Set.unmodifiable(_selected);
  bool isSelected(int page) => _selected.contains(page);
  bool get allSelected => _pageCount > 0 && _selected.length == _pageCount;

  /// The pages the new file gets, in the order of the source: the chosen ones
  /// for Extract, the others for Delete. What the tool is given.
  List<int> get keep => [
    for (var page = 1; page <= _pageCount; page++)
      if (_selected.contains(page) == (_mode == ExtractMode.extract)) page,
  ];

  ExtractSelection get selection {
    if (_selected.isEmpty) return ExtractSelection.none;
    if (_selected.length == _pageCount) return ExtractSelection.all;
    return ExtractSelection.ok;
  }

  bool get canUndo => _undo.isNotEmpty;
  bool get canRedo => _redo.isNotEmpty;

  RotateBlock get block {
    if (_phase != RotatePhase.ready || _signed == null) {
      return RotateBlock.notReady;
    }
    if (selection != ExtractSelection.ok) return RotateBlock.noChange;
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
    if (_pageCount != opened.pageCount) {
      _pageCount = opened.pageCount;
      _selected = {};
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

  /// Extract or Delete: what the new file is made of.
  void setMode(ExtractMode value) {
    if (value == _mode) return;
    _mode = value;
    if (!_nameEdited) {
      _name = ExportName.suggest(
        '${document.title} - '
        '${value == ExtractMode.extract ? 'Extracted' : 'Pages removed'}',
      );
    }
    notifyListeners();
  }

  void toggle(int page) {
    if (page < 1 || page > _pageCount) return;
    _change(
      _selected.contains(page)
          ? (Set.of(_selected)..remove(page))
          : (Set.of(_selected)..add(page)),
    );
  }

  void selectAll() =>
      _change({for (var page = 1; page <= _pageCount; page++) page});

  void clearSelection() => _change({});

  void _change(Set<int> next) {
    if (next.length == _selected.length && next.containsAll(_selected)) return;
    _undo.add(_selected);
    if (_undo.length > maxHistory) _undo.removeAt(0);
    _redo.clear();
    _selected = next;
    notifyListeners();
  }

  void undo() {
    if (_undo.isEmpty) return;
    _redo.add(_selected);
    _selected = _undo.removeLast();
    notifyListeners();
  }

  void redo() {
    if (_redo.isEmpty) return;
    _undo.add(_selected);
    _selected = _redo.removeLast();
    notifyListeners();
  }

  // The name.

  /// The person typed a name: it is theirs from now on.
  void setName(String value) {
    _name = value;
    _nameEdited = true;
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
