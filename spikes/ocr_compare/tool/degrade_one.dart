// One degradation at a time, to find which part of a "phone photo" hurts a page.
// For each page it writes <name>_<factor>.jpg for these factors:
//   turn    the page turned by 2.5 degrees (white around it)
//   shadow  a diagonal shadow from 0.72 to 1.0
//   noise   sensor noise
//   blur    a Gaussian blur of radius 1
//   jpeg    JPEG at quality 62
//   paper   grey paper (236) on a dark table, no turn
//   all     everything, as degrade.dart does
// Spike only; never imported by mobile/.
//
//   dart run degrade_one.dart <png dir> <out dir> <name,name,...>
import 'dart:io';
import 'dart:math' as math;

import 'package:image/image.dart' as img;

img.Image _grey(img.Image page) {
  final paper = page.clone()..convert(numChannels: 4);
  for (final px in paper) {
    final v = px.r.toInt() > 128 ? 236 : px.r.toInt() * 236 ~/ 255;
    px.r = v;
    px.g = v - 2;
    px.b = v - 8;
  }
  return paper;
}

void _shadow(img.Image canvas) {
  final w = canvas.width, h = canvas.height;
  for (final px in canvas) {
    final t = (px.x / w * 0.6 + px.y / h * 0.4);
    final gain = 0.72 + 0.28 * t;
    px.r = (px.r * gain).clamp(0, 255);
    px.g = (px.g * gain).clamp(0, 255);
    px.b = (px.b * gain).clamp(0, 255);
  }
}

void _noise(img.Image canvas, math.Random random) {
  for (final px in canvas) {
    final noise = (random.nextDouble() + random.nextDouble() + random.nextDouble() - 1.5) * 22;
    px.r = (px.r + noise).clamp(0, 255);
    px.g = (px.g + noise).clamp(0, 255);
    px.b = (px.b + noise).clamp(0, 255);
  }
}

img.Image _turn(img.Image page, double angle, img.Color fill) {
  final turned = img.copyRotate(page, angle: angle, interpolation: img.Interpolation.cubic);
  final canvas = img.Image(width: page.width, height: page.height, numChannels: 3);
  img.fill(canvas, color: fill);
  img.compositeImage(
    canvas,
    turned,
    dstX: (page.width - turned.width) ~/ 2,
    dstY: (page.height - turned.height) ~/ 2,
  );
  return canvas;
}

void main(List<String> args) {
  final pngDir = Directory(args[0]);
  final out = Directory(args[1])..createSync(recursive: true);
  final names = args[2].split(',');
  final random = math.Random(2026);
  for (final name in names) {
    final page = img.decodePng(File('${pngDir.path}/$name.png').readAsBytesSync())!;
    final rgb = page.clone()..convert(numChannels: 3);
    void save(String factor, img.Image image, int quality) =>
        File('${out.path}/${name}_$factor.jpg').writeAsBytesSync(img.encodeJpg(image, quality: quality));

    save('turn', _turn(rgb, 2.5, img.ColorRgb8(255, 255, 255)), 95);
    final shadow = rgb.clone();
    _shadow(shadow);
    save('shadow', shadow, 95);
    final noisy = rgb.clone();
    _noise(noisy, random);
    save('noise', noisy, 95);
    save('blur', img.gaussianBlur(rgb.clone(), radius: 1), 95);
    save('jpeg', rgb, 62);
    final paper = _grey(page)..convert(numChannels: 3);
    final table = img.Image(width: page.width, height: page.height, numChannels: 3);
    img.fill(table, color: img.ColorRgb8(70, 62, 55));
    img.compositeImage(table, paper);
    save('paper', table, 95);
    // all of it
    final every = _turn(_grey(page), 2.5, img.ColorRgb8(70, 62, 55));
    _shadow(every);
    _noise(every, random);
    save('all', img.gaussianBlur(every, radius: 1), 62);
    stdout.writeln('$name done');
  }
}
