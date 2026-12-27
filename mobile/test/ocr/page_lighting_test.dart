// The lighting of a page picture (core/ocr/page_lighting.dart): even pages are
// left alone, a photograph with a shadow or a lamp on one side is flagged.

import 'dart:typed_data';

import 'package:document_app/core/ocr/ocr_engine.dart';
import 'package:document_app/core/ocr/page_lighting.dart';
import 'package:flutter_test/flutter_test.dart';

const _width = 400;
const _height = 560;

/// A white page with lines of "text" (dark bars), lit by [light] (0 to 1) at
/// each pixel.
OcrImage _page({double Function(int x, int y)? light}) {
  final gray = Uint8List(_width * _height);
  for (var y = 0; y < _height; y++) {
    for (var x = 0; x < _width; x++) {
      final line = y % 28 > 18 && x > 40 && x < _width - 40;
      final paper = line ? 40 : 240;
      gray[y * _width + x] = (paper * (light?.call(x, y) ?? 1)).round();
    }
  }
  return OcrImage(gray: gray, width: _width, height: _height);
}

void main() {
  test('a page lit evenly is 1 and is read as it is', () {
    final page = _page();
    expect(pageLightingRatio(page), closeTo(1, 0.01));
    expect(needsFlatBackground(page), isFalse);
  });

  test('a shadow from one side flags the page', () {
    final page = _page(light: (x, y) => 0.6 + 0.4 * x / _width);
    expect(pageLightingRatio(page), lessThan(0.8));
    expect(needsFlatBackground(page), isTrue);
  });

  test('a vertical gradient (a page held in shade) flags it too', () {
    final page = _page(light: (x, y) => 0.65 + 0.35 * y / _height);
    expect(needsFlatBackground(page), isTrue);
  });

  test('a slight, ordinary shading does not', () {
    final page = _page(light: (x, y) => 0.95 + 0.05 * x / _width);
    expect(needsFlatBackground(page), isFalse);
  });

  test('one dark picture on the page does not move the ratio', () {
    final gray = Uint8List.fromList(_page().gray);
    // A dark block the size of two grid blocks near the middle.
    for (var y = 200; y < 290; y++) {
      for (var x = 120; x < 200; x++) {
        gray[y * _width + x] = 30;
      }
    }
    final page = OcrImage(gray: gray, width: _width, height: _height);
    expect(needsFlatBackground(page), isFalse);
  });

  test('a picture too small to measure is read as it is', () {
    final tiny = OcrImage(gray: Uint8List(6), width: 3, height: 2);
    expect(pageLightingRatio(tiny), 1);
    expect(needsFlatBackground(tiny), isFalse);
  });

  test('a black picture is not divided by zero', () {
    final black = OcrImage(
      gray: Uint8List(_width * _height),
      width: _width,
      height: _height,
    );
    expect(pageLightingRatio(black), 1);
  });
}
