import 'dart:typed_data';

import 'package:document_app/core/ocr/ocr_engine.dart';

/// How evenly a page picture is lit, from 1 (the paper is as bright everywhere)
/// down to 0. The paper level is taken in a grid of blocks over the middle of
/// the page (the edge of a photograph shows the table, not the paper), and the
/// ratio is that of the dark end to the bright end of the blocks, so one dark
/// picture or a stain on the page does not move it.
///
/// A scanned page is even, a phone photograph of paper in a lamp's light or in
/// shade is not, and that is what makes the engine's own thresholding fail, so
/// the engine is told to flatten the background first (see [needsFlatBackground]).
double pageLightingRatio(OcrImage image) {
  const columns = 10;
  const rows = 14;
  final left = image.width ~/ 10;
  final top = image.height ~/ 10;
  final blockWidth = (image.width - 2 * left) ~/ columns;
  final blockHeight = (image.height - 2 * top) ~/ rows;
  if (blockWidth < 8 || blockHeight < 8) return 1;
  final stepX = blockWidth ~/ 24 + 1;
  final stepY = blockHeight ~/ 24 + 1;
  final levels = <int>[];
  final counts = Uint32List(256);
  for (var row = 0; row < rows; row++) {
    for (var column = 0; column < columns; column++) {
      counts.fillRange(0, 256, 0);
      var seen = 0;
      for (
        var y = top + row * blockHeight;
        y < top + (row + 1) * blockHeight;
        y += stepY
      ) {
        final line = y * image.width;
        for (
          var x = left + column * blockWidth;
          x < left + (column + 1) * blockWidth;
          x += stepX
        ) {
          counts[image.gray[line + x]]++;
          seen++;
        }
      }
      // The paper is the bright part of the block: its 85th percentile.
      final target = seen * 85 ~/ 100;
      var cumulative = 0;
      var level = 255;
      for (var value = 0; value < 256; value++) {
        cumulative += counts[value];
        if (cumulative > target) {
          level = value;
          break;
        }
      }
      levels.add(level);
    }
  }
  levels.sort();
  final dark = levels[levels.length ~/ 10];
  final bright = levels[levels.length * 9 ~/ 10];
  return bright == 0 ? 1 : dark / bright;
}

/// Below this ratio the page is read after its background is flattened.
const double unevenLightingRatio = 0.9;

/// Whether the light on [image] is uneven enough that it is better read after
/// the background is flattened.
bool needsFlatBackground(OcrImage image) =>
    pageLightingRatio(image) < unevenLightingRatio;
