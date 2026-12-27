// The size a PDF page is drawn at before it is read (features/ocr/data/page_pixels.dart).
import 'package:document_app/features/ocr/data/page_pixels.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('an A4 page is drawn at 200 dpi', () {
    final size = pdfPageSize(595.28, 841.89);
    expect((size.width, size.height, size.dpi), (1654, 2339, 200));
  });

  test('a large page is made smaller, never over the longest side', () {
    final a3 = pdfPageSize(841.89, 1190.55);
    expect(a3.height, ocrLongSide);
    expect(a3.dpi, 157);
  });

  test('a page declared smaller than A5 is drawn as large as an A5', () {
    // A scanned book whose pages say 246 x 391 points: 200 dpi of that is 684 x 1087
    // pixels, a third of what the scan holds.
    final size = pdfPageSize(246, 391);
    expect(size.height, ocrLeastPdfLongSide);
    expect(size.width, 1032);
    expect(size.dpi, 302);
    // A5 itself stays at 200 dpi.
    expect(pdfPageSize(419.53, 595.28).dpi, 200);
  });

  test('a tiny page is not blown up without end', () {
    final size = pdfPageSize(80, 100);
    expect(size.dpi, 600);
    expect(size.height, 833);
  });

  test('a page whose size cannot be true gives no resolution', () {
    // A photograph saved as a PDF at one point for each pixel: 56 inches long. The
    // engine refuses a resolution under 50, so the page could not be read at all.
    final photo = pdfPageSize(3024, 4032);
    expect((photo.width, photo.height), (1950, 2600));
    expect(photo.dpi, isNull);
  });

  test('every size gives a picture and a resolution the engine accepts', () {
    for (final (w, h) in [
      (1.0, 1.0),
      (72.0, 14400.0),
      (14400.0, 14400.0),
      (300.0, 20.0),
    ]) {
      final size = pdfPageSize(w, h);
      expect(size.width, inInclusiveRange(1, ocrLongSide));
      expect(size.height, inInclusiveRange(1, ocrLongSide));
      if (size.dpi != null) expect(size.dpi, inInclusiveRange(50, 600));
    }
  });
}
