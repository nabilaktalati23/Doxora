// Brings each picture to the width the app would draw its page at (about 200 dpi):
// 1240 px for a book page, 1654 px for an A4 page. Pictures already wider are kept.
// Spike only.
//   dart run upscale.dart <in dir> <out dir> <A4 name prefix,...>
import 'dart:io';

import 'package:image/image.dart' as img;

void main(List<String> a) {
  final out = Directory(a[1])..createSync(recursive: true);
  final a4 = a[2].split(',');
  for (final f in Directory(a[0]).listSync().whereType<File>().where((f) => f.path.endsWith('.jpg'))) {
    final name = f.uri.pathSegments.last;
    final src = img.decodeJpg(f.readAsBytesSync())!;
    final target = a4.any(name.startsWith) ? 1654 : 1240;
    final done = src.width >= target ? src : img.copyResize(src, width: target, interpolation: img.Interpolation.cubic);
    File('${out.path}/$name').writeAsBytesSync(img.encodeJpg(done, quality: 92));
    stdout.writeln('$name ${src.width} -> ${done.width}');
  }
}
