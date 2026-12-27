// A phone photo made the way a camera makes it: the page is turned and spoiled at
// twice the resolution, and only then brought down to the page size the app works at
// (so a thin stroke is averaged from several pixels instead of being smeared by
// turning an already small picture). Spike only.
//   dart run degrade_hi.dart <hi-res png> <out jpg> <angle> [quality]
import 'dart:io';
import 'dart:math' as math;

import 'package:image/image.dart' as img;

void main(List<String> a) {
  final page = img.decodePng(File(a[0]).readAsBytesSync())!;
  final angle = double.parse(a[2]);
  final quality = a.length > 3 ? int.parse(a[3]) : 62;
  final random = math.Random(2026);
  final paper = page.clone()..convert(numChannels: 4);
  for (final px in paper) {
    final v = px.r.toInt() > 128 ? 236 : px.r.toInt() * 236 ~/ 255;
    px.r = v;
    px.g = v - 2;
    px.b = v - 8;
  }
  final turned = img.copyRotate(paper, angle: angle, interpolation: img.Interpolation.cubic);
  final canvas = img.Image(width: page.width, height: page.height, numChannels: 3);
  img.fill(canvas, color: img.ColorRgb8(70, 62, 55));
  img.compositeImage(canvas, turned, dstX: (page.width - turned.width) ~/ 2, dstY: (page.height - turned.height) ~/ 2);
  final w = canvas.width, h = canvas.height;
  for (final px in canvas) {
    final t = (px.x / w * 0.6 + px.y / h * 0.4);
    final gain = 0.72 + 0.28 * t;
    final noise = (random.nextDouble() + random.nextDouble() + random.nextDouble() - 1.5) * 22;
    px.r = (px.r * gain + noise).clamp(0, 255);
    px.g = (px.g * gain + noise).clamp(0, 255);
    px.b = (px.b * gain + noise).clamp(0, 255);
  }
  final soft = img.gaussianBlur(canvas, radius: 2);
  final small = img.copyResize(soft, width: page.width ~/ 2, interpolation: img.Interpolation.average);
  File(a[1]).writeAsBytesSync(img.encodeJpg(small, quality: quality));
}
