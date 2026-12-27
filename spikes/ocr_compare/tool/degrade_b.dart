// The second, independent set of degraded pages (accuracy study, step B): the same
// twelve rendered pages as `degrade.dart`, degraded in three other ways, so that a
// setting chosen on the first set can be tried on pictures it was not chosen on.
//   <name>_b1.jpg  a lamp from the left: a stronger turn, the shadow on the other
//                  side, strong noise, a smaller picture scaled up, JPEG 50.
//   <name>_b2.jpg  held far and soft: almost straight, a vertical shadow, a larger
//                  blur, a small picture scaled up, a faded paper, JPEG 55.
//   <name>_b3.jpg  a crumpled sheet: a turn, a blotchy light that is not a ramp,
//                  dark corners, speckles, JPEG 40.
// The truth of a page is the truth of the page it comes from (not touched). The
// seeds differ from the first set (2026), and are fixed so the set can be made again.
// Spike only; never imported by mobile/.
//
//   dart run degrade_b.dart <png dir> <out dir>
import 'dart:io';
import 'dart:math' as math;

import 'package:image/image.dart' as img;

img.Image _onTable(img.Image page, double angle, int paperGrey) {
  final paper = page.clone()..convert(numChannels: 4);
  for (final px in paper) {
    final v = px.r.toInt() > 128 ? paperGrey : px.r.toInt() * paperGrey ~/ 255;
    px.r = v;
    px.g = v - 2;
    px.b = v - 8;
  }
  final turned = img.copyRotate(paper, angle: angle, interpolation: img.Interpolation.cubic);
  final canvas = img.Image(width: page.width, height: page.height, numChannels: 3);
  img.fill(canvas, color: img.ColorRgb8(64, 58, 52));
  img.compositeImage(canvas, turned, dstX: (page.width - turned.width) ~/ 2, dstY: (page.height - turned.height) ~/ 2);
  return canvas;
}

/// A picture taken from a smaller sensor: scaled down, then up again.
img.Image _resampled(img.Image image, double factor) {
  final small = img.copyResize(image, width: (image.width * factor).round(), interpolation: img.Interpolation.average);
  return img.copyResize(small, width: image.width, height: image.height, interpolation: img.Interpolation.linear);
}

void main(List<String> args) {
  final pngDir = Directory(args[0]);
  final out = Directory(args[1])..createSync(recursive: true);
  final files = pngDir.listSync().whereType<File>().where((f) => f.path.endsWith('.png')).toList()
    ..sort((a, b) => a.path.compareTo(b.path));
  final random = math.Random(7311);
  double noise(double spread) => (random.nextDouble() + random.nextDouble() + random.nextDouble() - 1.5) * spread;
  for (final file in files) {
    final name = file.uri.pathSegments.last.replaceAll('.png', '');
    final page = img.decodePng(file.readAsBytesSync())!;

    // b1: a lamp from the left
    final a1 = (random.nextBool() ? -1 : 1) * (3.0 + random.nextDouble() * 1.5);
    final c1 = _onTable(page, a1, 232);
    for (final px in c1) {
      final gain = 1.0 - 0.35 * (px.x / c1.width);
      final n = noise(30);
      px.r = (px.r * gain + n).clamp(0, 255);
      px.g = (px.g * gain + n).clamp(0, 255);
      px.b = (px.b * gain + n).clamp(0, 255);
    }
    File('${out.path}/${name}_b1.jpg').writeAsBytesSync(
      img.encodeJpg(img.gaussianBlur(_resampled(c1, 0.7), radius: 1), quality: 50),
    );

    // b2: held far and soft
    final a2 = (random.nextDouble() - 0.5) * 1.0;
    final c2 = _onTable(page, a2, 214);
    for (final px in c2) {
      final gain = 0.62 + 0.38 * (px.y / c2.height);
      final n = noise(14);
      px.r = (px.r * gain + 16 + n).clamp(0, 255);
      px.g = (px.g * gain + 14 + n).clamp(0, 255);
      px.b = (px.b * gain + 10 + n).clamp(0, 255);
    }
    File('${out.path}/${name}_b2.jpg').writeAsBytesSync(
      img.encodeJpg(img.gaussianBlur(_resampled(c2, 0.6), radius: 2), quality: 55),
    );

    // b3: a crumpled sheet
    final a3 = (random.nextBool() ? -1 : 1) * (2.0 + random.nextDouble() * 1.0);
    final c3 = _onTable(page, a3, 228);
    final p1 = random.nextDouble() * 6.28, p2 = random.nextDouble() * 6.28, p3 = random.nextDouble() * 6.28;
    final w = c3.width, h = c3.height;
    for (final px in c3) {
      final u = px.x / w, v = px.y / h;
      final blotch = 0.82 + 0.10 * math.sin(u * 9 + p1) + 0.08 * math.sin(v * 7 + p2) + 0.06 * math.sin((u + v) * 13 + p3);
      final dx = u - 0.5, dy = v - 0.5;
      final vignette = 1.0 - 0.9 * (dx * dx + dy * dy);
      final gain = blotch * vignette;
      final speck = random.nextDouble() < 0.004 ? -90.0 : 0.0;
      final n = noise(20) + speck;
      px.r = (px.r * gain + n).clamp(0, 255);
      px.g = (px.g * gain + n).clamp(0, 255);
      px.b = (px.b * gain + n).clamp(0, 255);
    }
    File('${out.path}/${name}_b3.jpg').writeAsBytesSync(
      img.encodeJpg(img.gaussianBlur(c3, radius: 1), quality: 40),
    );
    stdout.writeln('$name  b1 ${a1.toStringAsFixed(2)}°  b2 ${a2.toStringAsFixed(2)}°  b3 ${a3.toStringAsFixed(2)}°');
  }
}
