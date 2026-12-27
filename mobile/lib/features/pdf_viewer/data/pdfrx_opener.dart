import 'dart:io';

import 'package:document_app/features/pdf_viewer/domain/pdf_opener.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pdfrx/pdfrx.dart';

/// PDFium through `pdfrx`: the only place the app talks to it. Nothing here
/// writes a file: a document is opened read-only and drawn.
class PdfrxOpener implements PdfOpener {
  const PdfrxOpener();

  static Future<void>? _initialized;

  /// Loads PDFium once, on the first PDF that is opened (not at start-up).
  /// Everything that uses `pdfrx` waits for this first.
  static Future<void> ensureInitialized() =>
      _initialized ??= pdfrxFlutterInitialize();

  @override
  Future<OpenedPdf> open(String path, {String? password}) async {
    if (!File(path).existsSync()) {
      throw const PdfOpenException(PdfOpenErrorCode.unreadable, 'no file');
    }
    await ensureInitialized();
    // The provider hands the password over once; asked again, the first one was
    // not right, so it answers "no more" and the open fails as a wrong password.
    var asked = false;
    try {
      final document = await PdfDocument.openFile(
        path,
        passwordProvider: () {
          if (asked) return null;
          asked = true;
          return password;
        },
        firstAttemptByEmptyPassword: password == null,
      );
      return PdfrxOpenedPdf(document, wasProtected: password != null);
    } on PdfPasswordException {
      throw PdfOpenException(
        password == null
            ? PdfOpenErrorCode.passwordRequired
            : PdfOpenErrorCode.wrongPassword,
      );
    } on PdfException catch (e) {
      throw PdfOpenException(
        PdfOpenErrorCode.damaged,
        e.runtimeType.toString(),
      );
    } on FileSystemException {
      throw const PdfOpenException(PdfOpenErrorCode.unreadable);
    } catch (e) {
      throw PdfOpenException(
        PdfOpenErrorCode.damaged,
        e.runtimeType.toString(),
      );
    }
  }
}

/// A PDF opened by [PdfrxOpener]: its `pdfrx` document, for the viewer and for
/// the tools that take pages from it.
class PdfrxOpenedPdf implements OpenedPdf {
  PdfrxOpenedPdf(this.document, {required this.wasProtected});

  final PdfDocument document;

  @override
  final bool wasProtected;

  @override
  int get pageCount => document.pages.length;

  @override
  void dispose() => document.dispose();
}

/// The `pdfrx` viewer, set up for reading only: no links, no text selection,
/// a small image cache, the page background the design gives it.
class PdfrxReadingView implements PdfReadingView {
  const PdfrxReadingView({this.maxImageBytesCachedOnMemory = 64 * 1024 * 1024});

  /// How much of the pictures of pages the viewer may keep (the viewer's own
  /// default is 100 MB).
  final int maxImageBytesCachedOnMemory;

  @override
  Widget build(
    BuildContext context,
    OpenedPdf pdf, {
    required PdfViewListener listener,
    required Color background,
  }) {
    final opened = pdf as PdfrxOpenedPdf;
    return _PdfrxView(
      document: opened.document,
      listener: listener,
      background: background,
      maxImageBytes: maxImageBytesCachedOnMemory,
    );
  }
}

class _PdfrxView extends StatefulWidget {
  const _PdfrxView({
    required this.document,
    required this.listener,
    required this.background,
    required this.maxImageBytes,
  });

  final PdfDocument document;
  final PdfViewListener listener;
  final Color background;
  final int maxImageBytes;

  @override
  State<_PdfrxView> createState() => _PdfrxViewState();
}

class _PdfrxViewState extends State<_PdfrxView> implements PdfViewControl {
  final PdfViewerController _controller = PdfViewerController();
  late final PdfDocumentRefDirect _ref = PdfDocumentRefDirect(
    widget.document,
    // The screen owns the document and lets it go when it closes.
    autoDispose: false,
  );

  @override
  Future<void> goToPage(int pageNumber) =>
      _controller.goToPage(pageNumber: pageNumber);

  @override
  Widget build(BuildContext context) {
    return PdfViewer(
      _ref,
      controller: _controller,
      params: PdfViewerParams(
        backgroundColor: widget.background,
        maxImageBytesCachedOnMemory: widget.maxImageBytes,
        // Reading only: links and text selection are off.
        textSelectionParams: const PdfTextSelectionParams(enabled: false),
        linkHandlerParams: null,
        onViewerReady: (document, controller) => widget.listener.ready(this),
        onPageChanged: (page) {
          if (page != null) widget.listener.pageChanged(page);
        },
      ),
    );
  }
}
