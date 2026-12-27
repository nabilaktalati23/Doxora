// Cuts the bottom strip (last 12 %) of every picture of a folder (spike tool).
//   dart run strip.dart <in dir> <out dir>
import 'dart:io';

import 'package:image/image.dart' as img;

void main(List<String> a) {
  for (final f in Directory(a[0]).listSync().whereType<File>()) {
    final name = f.uri.pathSegments.last;
    final isPng = name.endsWith('.png');
    if (!isPng && !name.endsWith('.jpg')) continue;
    final src = img.decodeImage(f.readAsBytesSync())!;
    final y = (src.height * 0.88).round();
    final out = img.copyCrop(src, x: 0, y: y, width: src.width, height: src.height - y);
    File('${a[1]}/$name').writeAsBytesSync(isPng ? img.encodePng(out) : img.encodeJpg(out, quality: 92));
  }
}
