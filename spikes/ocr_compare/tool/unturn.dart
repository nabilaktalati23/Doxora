// Turns the pictures of a folder back by a known angle (spike: the best a deskew could do).
//   dart run unturn.dart <in dir> <out dir> <angle degrees> <suffix to cut>
import 'dart:io';

import 'package:image/image.dart' as img;

void main(List<String> a) {
  final out = Directory(a[1])..createSync(recursive: true);
  final angle = double.parse(a[2]);
  for (final f in Directory(a[0]).listSync().whereType<File>().where((f) => f.path.endsWith('_turn.jpg'))) {
    final src = img.decodeJpg(f.readAsBytesSync())!;
    final back = img.copyRotate(src, angle: -angle, interpolation: img.Interpolation.cubic);
    final canvas = img.Image(width: src.width, height: src.height, numChannels: 3);
    img.fill(canvas, color: img.ColorRgb8(255, 255, 255));
    img.compositeImage(canvas, back, dstX: (src.width - back.width) ~/ 2, dstY: (src.height - back.height) ~/ 2);
    File('${out.path}/${f.uri.pathSegments.last}').writeAsBytesSync(img.encodeJpg(canvas, quality: 95));
  }
}
