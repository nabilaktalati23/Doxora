import 'dart:math' as math;

import 'package:document_app/core/utils/cancel_token.dart';

export 'package:document_app/core/utils/cancel_token.dart';

/// The page the pictures are put on.
enum PdfPaper {
  /// Each page has the shape of its picture: no borders, no margins.
  fit,

  /// A4, portrait or landscape to suit the picture.
  a4,

  /// US Letter, portrait or landscape to suit the picture.
  letter,
}

/// How the pictures are laid on the pages of a PDF.
///
/// The layout decides the size and place of a picture on its page. It does not
/// depend on how many pixels the picture has, so a High and a Standard export of
/// the same scan have the same pages and differ only in sharpness and file size.
class PdfLayout {
  const PdfLayout._(this.paper, this.marginMm);

  /// Each page the shape of its picture, no margin (the default).
  const PdfLayout.fit() : this._(PdfPaper.fit, 0);

  /// A4 pages with a margin of [marginMm] (10 mm by default).
  const PdfLayout.a4({double marginMm = defaultMarginMm})
    : this._(PdfPaper.a4, marginMm);

  /// US Letter pages with a margin of [marginMm] (10 mm by default).
  const PdfLayout.letter({double marginMm = defaultMarginMm})
    : this._(PdfPaper.letter, marginMm);

  static const double defaultMarginMm = 10;

  final PdfPaper paper;

  /// The margin on every side, in millimetres; always 0 for [PdfPaper.fit].
  final double marginMm;

  @override
  bool operator ==(Object other) =>
      other is PdfLayout && other.paper == paper && other.marginMm == marginMm;

  @override
  int get hashCode => Object.hash(paper, marginMm);

  @override
  String toString() => 'PdfLayout(${paper.name}, $marginMm mm)';
}

/// One picture to put on one page.
class PdfPageInput {
  const PdfPageInput({required this.path, this.rotation = 0});

  /// A JPEG file. Its bytes are put in the PDF as they are.
  final String path;

  /// How many degrees clockwise a viewer turns the picture to show it upright:
  /// 0, 90, 180 or 270. The picture itself is never changed.
  final int rotation;
}

/// What to write.
class PdfJob {
  const PdfJob({
    required this.pages,
    required this.outputPath,
    this.title,
    this.layout = const PdfLayout.fit(),
  });

  /// The pages, in the order they will have.
  final List<PdfPageInput> pages;

  /// Where the PDF is written. An existing file there is replaced only when the
  /// new one is complete and checked.
  final String outputPath;

  /// The document title (any text, Turkish and Arabic included), or null.
  final String? title;

  final PdfLayout layout;
}

/// A finished PDF.
class PdfResult {
  const PdfResult({
    required this.path,
    required this.pageCount,
    required this.bytes,
  });

  final String path;
  final int pageCount;
  final int bytes;
}

/// Where a PDF is, for a progress bar.
class PdfProgress {
  const PdfProgress({required this.done, required this.total});

  /// Pages written.
  final int done;

  /// Pages in the PDF.
  final int total;

  double get fraction => total == 0 ? 1 : done / total;
}

/// Why a PDF could not be made.
enum PdfErrorCode {
  /// The job has no page.
  noPages,

  /// The layout is not possible (a margin that leaves no room for a picture).
  invalidLayout,

  /// The output path is also the path of one of the pictures.
  outputIsInput,

  /// A picture file is missing or cannot be read.
  unreadableImage,

  /// A picture is not a JPEG a PDF can carry as it is: damaged, cut short,
  /// arithmetic coded, not 8 bits, or not grey or colour.
  unsupportedImage,

  /// The PDF could not be written (no access, a folder in the way).
  outputFailed,

  /// The PDF could not be written because the storage is full.
  noSpace,

  /// The PDF that was written failed its own check, so it was not kept.
  verificationFailed,
}

/// A failure that the caller can show or recover from.
class PdfException implements Exception {
  const PdfException(this.code, this.message, {this.pageIndex});

  final PdfErrorCode code;
  final String message;

  /// The page (0-based) the failure is about, when there is one.
  final int? pageIndex;

  @override
  String toString() =>
      'PdfException(${code.name}${pageIndex == null ? '' : ', page $pageIndex'}): $message';
}

/// A job that was stopped by its [CancelToken]. Nothing of it is kept.
class PdfCancelled implements Exception {
  const PdfCancelled();

  @override
  String toString() => 'PdfCancelled';
}

/// Where one picture goes on its page, in the terms of a PDF.
class PdfPlacement {
  const PdfPlacement({
    required this.mediaWidth,
    required this.mediaHeight,
    required this.rotate,
    required this.content,
  });

  /// The page box in points, **before** the page is turned: a page shown turned
  /// by 90 or 270 degrees has its width and height swapped here.
  final double mediaWidth;
  final double mediaHeight;

  /// The page's `/Rotate`, 0, 90, 180 or 270.
  final int rotate;

  /// The content stream that draws the picture.
  final String content;

  static const double _ptPerMm = 72 / 25.4;
  static const double _a4Long = 841.89;
  static const double _a4Short = 595.276;
  static const double _letterLong = 792;
  static const double _letterShort = 612;

  /// Works out the page for a picture of [imageWidth] x [imageHeight] pixels
  /// shown turned by [rotation] degrees.
  ///
  /// The picture is laid out in the page as it is **shown** (origin at the
  /// bottom left, y up), and a matrix puts that layout where the unturned page
  /// needs it, so that the same code serves all four rotations.
  static PdfPlacement of(
    PdfLayout layout,
    int imageWidth,
    int imageHeight,
    int rotation,
  ) {
    final turned = rotation % 180 != 0;
    final shownW = (turned ? imageHeight : imageWidth).toDouble();
    final shownH = (turned ? imageWidth : imageHeight).toDouble();

    double pageW, pageH, x, y, w, h;
    switch (layout.paper) {
      case PdfPaper.fit:
        final k = _a4Long / math.max(shownW, shownH);
        pageW = shownW * k;
        pageH = shownH * k;
        x = 0;
        y = 0;
        w = pageW;
        h = pageH;
      case PdfPaper.a4 || PdfPaper.letter:
        final a4 = layout.paper == PdfPaper.a4;
        final short = a4 ? _a4Short : _letterShort;
        final long = a4 ? _a4Long : _letterLong;
        final landscape = shownW > shownH;
        pageW = landscape ? long : short;
        pageH = landscape ? short : long;
        final margin = layout.marginMm * _ptPerMm;
        final roomW = pageW - 2 * margin;
        final roomH = pageH - 2 * margin;
        final k = math.min(roomW / shownW, roomH / shownH);
        w = shownW * k;
        h = shownH * k;
        x = (pageW - w) / 2;
        y = (pageH - h) / 2;
    }

    // The page before it is turned, and the picture's place on it. The picture
    // is drawn upright on that page and the page's /Rotate turns it, so the
    // place found on the shown page is carried back to the unturned one.
    final mediaW = turned ? pageH : pageW;
    final mediaH = turned ? pageW : pageH;
    final (ux, uy, uw, uh) = switch (rotation) {
      0 => (x, y, w, h),
      90 => (mediaW - y - h, x, h, w),
      180 => (mediaW - x - w, mediaH - y - h, w, h),
      270 => (y, mediaH - x - w, h, w),
      _ => throw ArgumentError.value(rotation, 'rotation', 'not 0/90/180/270'),
    };
    final content =
        'q ${_n(uw)} 0 0 ${_n(uh)} ${_n(ux)} ${_n(uy)} cm /Im0 Do Q';
    return PdfPlacement(
      mediaWidth: mediaW,
      mediaHeight: mediaH,
      rotate: rotation,
      content: content,
    );
  }

  /// A number as a PDF writes it: no exponent, at most three decimals.
  static String _n(double v) {
    var s = v.toStringAsFixed(3);
    if (s.contains('.')) {
      s = s.replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '');
    }
    return s == '-0' ? '0' : s;
  }

  /// [_n] for the writer of the page boxes.
  static String number(double v) => _n(v);
}

/// Puts pictures into a PDF.
///
/// The JPEG of each page is carried as it is, never decoded or re-encoded; the
/// PDF is written one page at a time to a temporary file, checked, and only then
/// renamed over the output, so a failure or a cancel leaves an existing PDF
/// exactly as it was and no partial file behind.
abstract interface class PdfEngine {
  /// Writes the PDF of [job]. Calls [onProgress] before the first page and after
  /// each one. Throws [PdfCancelled] if [cancel] was used, or a [PdfException].
  Future<PdfResult> imagesToPdf(
    PdfJob job, {
    void Function(PdfProgress progress)? onProgress,
    CancelToken? cancel,
  });
}
