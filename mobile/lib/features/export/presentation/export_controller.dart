import 'dart:async';

import 'package:document_app/core/pdf/pdf_engine.dart';
import 'package:document_app/features/documents/domain/document.dart';
import 'package:document_app/features/documents/domain/document_repository.dart';
import 'package:document_app/features/documents/domain/document_sharer.dart';
import 'package:document_app/features/export/domain/export_models.dart';
import 'package:document_app/features/export/domain/export_name.dart';
import 'package:material_ui/material_ui.dart';

/// Where the completion screen is.
enum ExportPhase {
  /// The options, waiting for the person to choose an action.
  idle,

  /// An export is running, with progress and Cancel.
  running,

  /// An export finished: the result.
  done,

  /// An export failed: the error, with Retry.
  failed,
}

/// A one-off message for a snackbar.
enum ExportNotice { cancelled, copySaved, copyFailed, shareFailed }

/// The state of the completion screen: the choices (name, quality, page size,
/// which pages for images), the running export and its result.
///
/// **Nothing is exported until [savePdf], [sharePdf] or [exportImages] is
/// called**, and each is called only by a button. The scan itself is never
/// changed by any of them.
///
/// Cancel gives the screen back within a moment: the export is told to stop and
/// the screen returns to its options at once, while the page being made finishes
/// in the background (a page cannot be stopped half way). The next export waits
/// for that to end first, so two never overlap.
class ExportController extends ChangeNotifier {
  ExportController({
    required this.documentId,
    required List<String> pageIds,
    required String initialName,
    required this.service,
    required this.documents,
    required this.sharer,
    required this.phoneSaver,
    required this.openPdf,
  }) : pageIds = List.unmodifiable(pageIds),
       _name = initialName,
       _selected = {...pageIds};

  final String documentId;

  /// The pages of the scan, in order.
  final List<String> pageIds;

  final ExportService service;
  final DocumentRepository documents;
  final DocumentSharer sharer;
  final PhoneFileSaver phoneSaver;

  /// The saved PDF as a stream, to copy it to the phone.
  final Stream<List<int>> Function(Document document) openPdf;

  // The choices.

  String _name;
  ExportQuality _quality = ExportQuality.high;
  PdfPaper _paper = PdfPaper.fit;
  bool _choosing = false;
  Set<String> _selected;

  String get name => _name;
  ExportQuality get quality => _quality;
  PdfPaper get paper => _paper;

  /// Whether the pages are being chosen for the images.
  bool get choosing => _choosing;

  /// The chosen pages (all of them until the person chooses).
  Set<String> get selected => Set.unmodifiable(_selected);

  ExportNameProblem? get nameProblem => ExportName.problemOf(_name);

  void setName(String value) {
    if (value == _name) return;
    _name = value;
    notifyListeners();
  }

  void setQuality(ExportQuality value) {
    if (value == _quality || _phase == ExportPhase.running) return;
    _quality = value;
    notifyListeners();
  }

  void setPaper(PdfPaper value) {
    if (value == _paper || _phase == ExportPhase.running) return;
    _paper = value;
    notifyListeners();
  }

  void setChoosing(bool on) {
    if (on == _choosing || _phase == ExportPhase.running) return;
    _choosing = on;
    notifyListeners();
  }

  void togglePage(String pageId) {
    if (_phase == ExportPhase.running || !pageIds.contains(pageId)) return;
    if (!_selected.remove(pageId)) _selected.add(pageId);
    notifyListeners();
  }

  void selectAll() {
    if (_phase == ExportPhase.running) return;
    _selected = {...pageIds};
    notifyListeners();
  }

  // The state of the export.

  ExportPhase _phase = ExportPhase.idle;
  ExportKind? _kind;
  ExportProgress? _progress;
  ExportResult? _result;
  ExportErrorCode? _error;
  ExportNotice? _notice;
  Document? _saved;
  bool _copying = false;
  CancelToken? _token;
  int _run = 0;
  Future<void> _previous = Future.value();
  bool _disposed = false;

  ExportPhase get phase => _phase;

  /// The kind of the export that is running, finished or failed.
  ExportKind? get kind => _kind;
  ExportProgress? get progress => _progress;
  ExportResult? get result => _result;
  ExportErrorCode? get error => _error;
  ExportNotice? get notice => _notice;

  /// The saved document after Save as PDF, for Share and the copy to the phone.
  Document? get saved => _saved;

  /// Whether a copy to the phone is being written.
  bool get copying => _copying;

  void clearNotice() => _notice = null;

  /// Whether the export buttons can be used now.
  bool get canExport => _phase != ExportPhase.running && nameProblem == null;

  /// Whether Export as images can be used: pages must be chosen.
  bool get canExportImages => canExport && _selected.isNotEmpty;

  Future<void> savePdf() => _start(ExportKind.savePdf);

  Future<void> sharePdf() => _start(ExportKind.sharePdf);

  Future<void> exportImages() => _start(ExportKind.images);

  /// Runs the same export again after a failure.
  Future<void> retry() {
    final kind = _kind;
    if (kind == null) return Future.value();
    return _start(kind);
  }

  /// Back to the options after a result or an error.
  void backToOptions() {
    if (_phase == ExportPhase.running) return;
    _phase = ExportPhase.idle;
    _result = null;
    _error = null;
    notifyListeners();
  }

  ExportRequest _requestFor(ExportKind kind) => ExportRequest(
    documentId: documentId,
    kind: kind,
    name: ExportName.clean(_name),
    quality: _quality,
    paper: _paper,
    pageIds: kind == ExportKind.images && _selected.length < pageIds.length
        ? {..._selected}
        : null,
  );

  Future<void> _start(ExportKind kind) async {
    if (!canExport || (kind == ExportKind.images && _selected.isEmpty)) return;
    final token = CancelToken();
    _token = token;
    final run = ++_run;
    _phase = ExportPhase.running;
    _kind = kind;
    _progress = null;
    _result = null;
    _error = null;
    notifyListeners();

    final before = _previous;
    final finished = Completer<void>();
    _previous = finished.future;
    try {
      // A cancelled export may still be finishing its page.
      await before;
      if (token.isCancelled) return;
      final result = await service.export(
        _requestFor(kind),
        cancel: token,
        onProgress: (p) {
          if (run != _run || _disposed) return;
          _progress = p;
          notifyListeners();
        },
      );
      if (_disposed) return;
      // The export finished although Cancel was pressed at the last moment:
      // what is on the disk is what is shown, unless another export has begun.
      if (run != _run && !(run + 1 == _run && _phase == ExportPhase.idle)) {
        return;
      }
      // The saved document is read before the result is shown, so that Share and
      // the copy to the phone are ready the moment the buttons are.
      final saved = kind == ExportKind.savePdf
          ? await documents.get(documentId)
          : null;
      if (_disposed) return;
      _saved = saved;
      _result = result;
      _phase = ExportPhase.done;
      _notice = null;
      if (_name != result.name) _name = result.name;
    } on ExportCancelled {
      // The screen already went back to its options when Cancel was pressed.
      if (run == _run && _phase == ExportPhase.running) {
        _phase = ExportPhase.idle;
        _notice = ExportNotice.cancelled;
      }
    } on ExportException catch (e) {
      if (run == _run) {
        _error = e.code;
        _phase = ExportPhase.failed;
      }
    } catch (_) {
      if (run == _run) {
        _error = ExportErrorCode.unknown;
        _phase = ExportPhase.failed;
      }
    } finally {
      finished.complete();
      if (!_disposed) notifyListeners();
    }
  }

  /// Stops the running export and gives the screen back at once.
  void cancel() {
    if (_phase != ExportPhase.running) return;
    _token?.cancel();
    _run++;
    _phase = ExportPhase.idle;
    _progress = null;
    _notice = ExportNotice.cancelled;
    notifyListeners();
  }

  // After Save as PDF.

  /// Shares the saved PDF with the share sheet.
  Future<void> shareSaved() async {
    final document = _saved;
    if (document == null) return;
    try {
      await sharer.share([document]);
    } catch (_) {
      _notice = ExportNotice.shareFailed;
      notifyListeners();
    }
  }

  /// Saves a copy of the saved PDF where the person chooses on the phone.
  Future<void> saveCopyToPhone() async {
    final document = _saved;
    if (document == null || _copying) return;
    _copying = true;
    notifyListeners();
    try {
      final saved = await phoneSaver.savePdf(
        fileName: ExportName.pdfFileName(_result?.name ?? document.title),
        data: openPdf(document),
      );
      if (saved) _notice = ExportNotice.copySaved;
    } catch (_) {
      _notice = ExportNotice.copyFailed;
    } finally {
      _copying = false;
      if (!_disposed) notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _token?.cancel();
    super.dispose();
  }
}
