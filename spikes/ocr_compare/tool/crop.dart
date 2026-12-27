// Cuts a rectangle out of a picture and optionally scales it (spike tool).
//   dart run crop.dart <in.png> <out.png> <x> <y> <w> <h> [scale]
import 'dart:io';

import 'package:image/image.dart' as img;

void main(List<String> a) {
  final src = img.decodeImage(File(a[0]).readAsBytesSync())!;
  var out = img.copyCrop(src, x: int.parse(a[2]), y: int.parse(a[3]), width: int.parse(a[4]), height: int.parse(a[5]));
  if (a.length > 6) {
    final s = double.parse(a[6]);
    out = img.copyResize(out, width: (out.width * s).round(), interpolation: img.Interpolation.cubic);
  }
  File(a[1]).writeAsBytesSync(img.encodePng(out));
}
