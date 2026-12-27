import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:image/image.dart' as img;

void main() {
  final bytes = Uint8List(300 * 300 * 3);
  final im = img.Image.fromBytes(width: 300, height: 300, bytes: bytes.buffer, numChannels: 3);
  final jpg = img.encodeJpg(im, quality: 85);
  runApp(Text('${jpg.length}', textDirection: TextDirection.ltr));
}
