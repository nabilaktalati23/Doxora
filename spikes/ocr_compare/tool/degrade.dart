// Turns the rendered pages into the pictures the engines read:
//   <name>.jpg        the page as the app's "processed" copy: 200 dpi, JPEG 90.
//   <name>_photo.jpg  the page as a phone photo of paper: a slight turn, uneven light,
//                     blur, noise, grey paper, JPEG 62.
// Spike only; never imported by mobile/.
//
//   dart run degrade.dart <png dir> <out dir> <name,name,...photo names>
import 'dart:io';
import 'dart:math' as math;

import 'package:image/image.dart' as img;

void main(List<String> args) {
  final pngDir = Directory(args[0]);
  final out = Directory(args[1])..createSync(recursive: true);
  final photos = args[2].split(',').toSet();
  final random = math.Random(2026);
  var turn = 1;
  for (final file in pngDir.listSync().whereType<File>().where((f) => f.path.endsWith('.png'))) {
    final name = file.uri.pathSegments.last.replaceAll('.png', '');
    final page = img.decodePng(file.readAsBytesSync())!;
    File('${out.path}/$name.jpg').writeAsBytesSync(img.encodeJpg(page, quality: 90));
    if (!photos.contains(name)) continue;
    final angle = (turn.isEven ? -1 : 1) * (1.4 + random.nextDouble() * 1.2);
    turn++;
    // Grey paper, then the turn on a darker table.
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
    // Uneven light: a diagonal shadow from 0.72 to 1.0, and noise.
    final w = canvas.width, h = canvas.height;
    for (final px in canvas) {
      final t = (px.x / w * 0.6 + px.y / h * 0.4);
      final gain = 0.72 + 0.28 * t;
      final noise = (random.nextDouble() + random.nextDouble() + random.nextDouble() - 1.5) * 22;
      px.r = (px.r * gain + noise).clamp(0, 255);
      px.g = (px.g * gain + noise).clamp(0, 255);
      px.b = (px.b * gain + noise).clamp(0, 255);
    }
    final soft = img.gaussianBlur(canvas, radius: 1);
    File('${out.path}/${name}_photo.jpg').writeAsBytesSync(img.encodeJpg(soft, quality: 62));
    stdout.writeln('$name photo turn ${angle.toStringAsFixed(2)}');
  }
}
