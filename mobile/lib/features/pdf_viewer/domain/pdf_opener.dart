import 'package:material_ui/material_ui.dart';

/// Why a PDF could not be opened.
enum PdfOpenErrorCode {
  /// The file is protected and no password was given.
  passwordRequired,

  /// The file is protected and the password given was wrong.
  wrongPassword,

  /// The file is damaged, cut short, or not a PDF.
  damaged,

  /// The file could not be read (gone, or no access).
  unreadable,
}

/// A PDF that could not be opened. It never carries a password.
class PdfOpenException implements Exception {
  const PdfOpenException(this.code, [this.detail = '']);

  final PdfOpenErrorCode code;

  /// For the log, not the person.
  final String detail;

  @override
  String toString() => 'PdfOpenException(${code.name}): $detail';
}

/// A PDF that is open for reading. It holds the file's handle until [dispose];
/// nothing it does ever changes the file.
abstract interface class OpenedPdf {
  int get pageCount;

  /// Whether a password was needed to open it.
  bool get wasProtected;

  /// Lets go of the file.
  void dispose();
}

/// Opens PDFs. The real one is PDFium through `pdfrx`; tests use a fake.
abstract interface class PdfOpener {
  /// Opens the file at [path], with [password] if it is protected. Throws a
  /// [PdfOpenException]: [PdfOpenErrorCode.passwordRequired] if a password is
  /// needed and none was given, [PdfOpenErrorCode.wrongPassword] if it was not
  /// the right one. The password is used to open the file and kept nowhere.
  Future<OpenedPdf> open(String path, {String? password});
}

/// What the screen can tell a view of pages to do.
abstract interface class PdfViewControl {
  /// Scrolls so that [pageNumber] (1-based) is shown.
  Future<void> goToPage(int pageNumber);
}

/// What a view of pages tells the screen.
class PdfViewListener {
  const PdfViewListener({required this.pageChanged, required this.ready});

  /// The page (1-based) that is mostly in view changed.
  final void Function(int pageNumber) pageChanged;

  /// The view can be told to move.
  final void Function(PdfViewControl control) ready;
}

/// Draws the pages of an [OpenedPdf]: continuous vertical scroll, pinch and
/// double-tap zoom. The real one is the `pdfrx` viewer with links and text
/// selection off; tests use a fake that paints one box per page.
abstract interface class PdfReadingView {
  Widget build(
    BuildContext context,
    OpenedPdf pdf, {
    required PdfViewListener listener,
    required Color background,
  });
}
