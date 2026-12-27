import 'dart:io';

import 'package:document_app/core/utils/cancel_token.dart';
import 'package:document_app/features/pdf_viewer/domain/pdf_opener.dart';

/// What a rotation or a reordering changes and keeps, read from an open PDF:
/// the effective rotation of every page in quarter turns clockwise (0 to 3),
/// how many nodes its outline (bookmarks) has, and the size of every page
/// ([pageShapes], one text each, which a reordering follows from page to page).
/// The check after a rotation or a reordering compares the result with these.
class PdfFacts {
  const PdfFacts({
    required this.quarterTurns,
    required this.outlineNodes,
    this.pageShapes = const [],
  });

  final List<int> quarterTurns;
  final int outlineNodes;
  final List<String> pageShapes;
}

/// Puts the pages of several open PDFs into one new PDF file. The real one is
/// PDFium through `pdfrx`, saving with `saveTo` (never `encodePdf`, which keeps
/// the whole result in memory; record 0011); tests use a fake.
abstract interface class PdfPageAssembler {
  /// Writes the pages of [sources], in this order, to [output], which is
  /// created or replaced. The sources must stay open until it returns and are
  /// not changed. [cancel] is looked at while the file is made; a stop throws
  /// `ToolCancelled`. [onWritten] says how many bytes of [output] are written
  /// (the encoding before the first byte has no progress).
  Future<void> save(
    List<OpenedPdf> sources,
    File output, {
    required CancelToken cancel,
    void Function(int bytesWritten)? onWritten,
  });

  /// Writes the pages of [source] numbered in [pages] (1-based, in this order)
  /// to [output], which is created or replaced. The source must stay open until
  /// it returns and is not changed. [cancel] is looked at while the file is
  /// made; a stop throws `ToolCancelled`. A page that the source does not have
  /// is an [ArgumentError]. [onWritten] says how many bytes of [output] are
  /// written. The pages are imported into a new document, so a reordering
  /// (every page once, in another order) really changes the order; what the
  /// new document does not carry over is the source's bookmarks, page labels,
  /// forms, title and protection.
  Future<void> savePages(
    OpenedPdf source,
    List<int> pages,
    File output, {
    required CancelToken cancel,
    void Function(int bytesWritten)? onWritten,
  });

  /// Turns the pages of the open [source] by [quarterTurns] (one entry per page,
  /// 0 to 3 quarter turns clockwise added to what the page has) and writes the
  /// whole document to [output], which is created or replaced. The pages are
  /// turned in the document itself, so everything else it holds (bookmarks,
  /// page labels, forms, title, links, protection) is kept; only the pages'
  /// `/Rotate` changes. With [incremental] the bytes of the source are kept
  /// as they are and the change is appended after them (for a signed file).
  ///
  /// **The source is changed in memory** and must be let go of afterwards. The
  /// file it was opened from is never written. [cancel] is looked at while the
  /// file is made; a stop throws `ToolCancelled`. [onWritten] says how many
  /// bytes of [output] are written.
  Future<void> saveRotated(
    OpenedPdf source,
    List<int> quarterTurns,
    File output, {
    required CancelToken cancel,
    bool incremental = false,
    void Function(int bytesWritten)? onWritten,
  });

  /// Writes the open [source] as it is now to [output], which is created or
  /// replaced: the whole document, saved in place (everything it holds is kept;
  /// what an earlier step changed in memory, such as the images of a
  /// compression, is what is written). **A full save: a signed document stops
  /// being the signed one.** The file it was opened from is never written.
  /// [cancel] is looked at while the file is made; a stop throws `ToolCancelled`.
  /// [onWritten] says how many bytes of [output] are written.
  Future<void> saveDocument(
    OpenedPdf source,
    File output, {
    required CancelToken cancel,
    void Function(int bytesWritten)? onWritten,
  });

  /// The rotation of every page and the size of the outline of [pdf].
  Future<PdfFacts> factsOf(OpenedPdf pdf);

  /// The text of every page of [pdf], one string each (empty for a page that
  /// has none, a scanned page for instance): what a check of the order of the
  /// pages of a result is compared with.
  Future<List<String>> pageTexts(OpenedPdf pdf);

  /// How many pages [file] has, read by opening it again.
  Future<int> countPages(File file);
}
