import 'dart:math' as math;
import 'dart:typed_data';

import 'package:document_app/core/ocr/ocr_engine.dart';

/// The longest side, in pixels, a page is read at: A4 at about 250 dpi. A
/// larger picture is made smaller; a smaller one is read as it is.
const int ocrLongSide = 2600;

/// A PDF page is drawn at least this long, in pixels: an A5 page at 200 dpi. Some
/// scans say their page is far smaller than it is, and at 200 dpi of that size the
/// letters are too small to read. Measured on 14 real PDF pages (characters wrong,
/// mean): 18.8 % drawn 1,087 pixels long, 16.3 % at 1,350, 14.7 % at 1,650, 13.5 % at
/// 200 dpi of their true size; larger than that gained nothing.
const int ocrLeastPdfLongSide = 1640;

const double _pdfDpi = 200;
const double _mostPdfDpi = 600;

/// Under this a page is not printed text at its true size: the PDF holds a picture at
/// one point for each pixel, and the number would mislead the engine.
const int _leastTrueDpi = 100;

/// The size in pixels a PDF page of [width] by [height] points is drawn at to be read,
/// and its resolution, or no resolution when the declared size cannot be true.
({int width, int height, int? dpi}) pdfPageSize(double width, double height) {
  final longest = math.max(width, height);
  final atUsual = longest * _pdfDpi / 72;
  final pixels = atUsual.clamp(ocrLeastPdfLongSide, ocrLongSide).toDouble();
  final scale = math.min(
    atUsual >= ocrLeastPdfLongSide && atUsual <= ocrLongSide
        ? _pdfDpi / 72
        : pixels / longest,
    _mostPdfDpi / 72,
  );
  final dpi = (72 * scale).round();
  return (
    width: math.max(1, (width * scale).round()),
    height: math.max(1, (height * scale).round()),
    dpi: dpi >= _leastTrueDpi ? dpi : null,
  );
}

/// An [OcrImage] from 4-byte pixels. [redFirst] is true for RGBA (a decoded
/// picture) and false for BGRA (PDFium); the grey is the usual weighting of the
/// three colours. The alpha byte is ignored: pages are opaque.
OcrImage grayFromPixels(
  Uint8List pixels,
  int width,
  int height, {
  required bool redFirst,
  int? dpi,
}) {
  final gray = Uint8List(width * height);
  final r = redFirst ? 0 : 2;
  final b = redFirst ? 2 : 0;
  var from = 0;
  for (var i = 0; i < gray.length; i++, from += 4) {
    gray[i] =
        (pixels[from + r] * 77 +
            pixels[from + 1] * 150 +
            pixels[from + b] * 29) >>
        8;
  }
  return OcrImage(gray: gray, width: width, height: height, dpi: dpi);
}
