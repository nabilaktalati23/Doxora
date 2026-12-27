import 'dart:async';
import 'dart:io';

import 'package:document_app/features/documents/domain/document.dart';
import 'package:document_app/features/documents/domain/document_repository.dart';
import 'package:document_app/features/pdf_viewer/domain/pdf_opener.dart';
import 'package:material_ui/material_ui.dart';

/// Where the viewer is.
enum PdfViewerPhase {
  /// The file is being opened.
  opening,

  /// The file is protected: the screen asks for the password.
  needsPassword,

  /// The pages can be drawn.
  ready,

  /// The file could not be opened.
  failed,
}

/// The state of the PDF viewer: opening, the password question, the page in
/// view, and what is recorded about the document.
///
/// **The file is only read.** Opening records that the document was opened and,
/// if the page count was not known, the page count; nothing is ever written to
/// the PDF. A password goes from the person to the opener and is kept nowhere.
class PdfViewerController extends ChangeNotifier {
  PdfViewerController({
    required this.document,
    required this.file,
    required this.opener,
    this.documents,
  });

  final Document document;
  final File file;
  final PdfOpener opener;

  /// Where the opening is recorded; null records nothing.
  final DocumentRepository? documents;

  PdfViewerPhase _phase = PdfViewerPhase.opening;
  OpenedPdf? _pdf;
  PdfOpenErrorCode? _failure;
  bool _wrongPassword = false;
  bool _gaveUp = false;
  int _page = 1;
  PdfViewControl? _control;
  bool _disposed = false;
  int _attempt = 0;

  PdfViewerPhase get phase => _phase;
  OpenedPdf? get pdf => _pdf;

  /// Why it could not be opened, when [phase] is [PdfViewerPhase.failed].
  PdfOpenErrorCode? get failure => _failure;

  /// Whether the last password was wrong, when [phase] is
  /// [PdfViewerPhase.needsPassword].
  bool get wrongPassword => _wrongPassword;

  /// The person gave up the password question: the screen closes.
  bool get gaveUp => _gaveUp;

  /// The page (1-based) in view.
  int get page => _page;
  int get pageCount => _pdf?.pageCount ?? document.pageCount ?? 0;

  /// Starts opening. Call once.
  Future<void> open() => _open(null);

  /// Opens again after a failure.
  Future<void> retry() {
    if (_phase != PdfViewerPhase.failed) return Future.value();
    return _open(null);
  }

  /// The person typed a password. It is passed on and not kept.
  Future<void> submitPassword(String password) {
    if (_phase != PdfViewerPhase.needsPassword) return Future.value();
    return _open(password);
  }

  /// The person gave up the password question.
  void cancelPassword() {
    if (_phase != PdfViewerPhase.needsPassword) return;
    _gaveUp = true;
    notifyListeners();
  }

  Future<void> _open(String? password) async {
    final attempt = ++_attempt;
    _phase = PdfViewerPhase.opening;
    _failure = null;
    notifyListeners();
    try {
      final opened = await opener.open(file.path, password: password);
      if (_disposed || attempt != _attempt) {
        opened.dispose();
        return;
      }
      _pdf = opened;
      _wrongPassword = false;
      _phase = PdfViewerPhase.ready;
      notifyListeners();
      unawaited(_record(opened));
    } on PdfOpenException catch (e) {
      if (_disposed || attempt != _attempt) return;
      switch (e.code) {
        case PdfOpenErrorCode.passwordRequired:
          _wrongPassword = false;
          _phase = PdfViewerPhase.needsPassword;
        case PdfOpenErrorCode.wrongPassword:
          _wrongPassword = true;
          _phase = PdfViewerPhase.needsPassword;
        case PdfOpenErrorCode.damaged || PdfOpenErrorCode.unreadable:
          _failure = e.code;
          _phase = PdfViewerPhase.failed;
      }
      notifyListeners();
    } catch (_) {
      if (_disposed || attempt != _attempt) return;
      _failure = PdfOpenErrorCode.damaged;
      _phase = PdfViewerPhase.failed;
      notifyListeners();
    }
  }

  /// Notes that the document was opened, and its page count if it was not
  /// known. A failure here never stops the reading.
  Future<void> _record(OpenedPdf opened) async {
    final repository = documents;
    if (repository == null) return;
    try {
      await repository.markOpened(document.id);
      if (document.pageCount != opened.pageCount) {
        final current = await repository.get(document.id);
        if (current != null && current.pageCount != opened.pageCount) {
          await repository.update(
            current.copyWith(pageCount: opened.pageCount),
          );
        }
      }
    } catch (_) {
      // Not being able to note it does not change what the person reads.
    }
  }

  // The pages.

  /// A view of the pages says which page is in view.
  void pageChanged(int page) {
    final count = pageCount;
    final next = count == 0 ? page : page.clamp(1, count);
    if (next == _page) return;
    _page = next;
    if (!_disposed) notifyListeners();
  }

  /// A view of the pages can be told to move.
  void ready(PdfViewControl control) => _control = control;

  /// Scrolls to [pageNumber] (1-based); false if it is not a page.
  Future<bool> goTo(int pageNumber) async {
    if (pageNumber < 1 || pageNumber > pageCount) return false;
    await _control?.goToPage(pageNumber);
    pageChanged(pageNumber);
    return true;
  }

  @override
  void dispose() {
    _disposed = true;
    _control = null;
    _pdf?.dispose();
    _pdf = null;
    super.dispose();
  }
}
