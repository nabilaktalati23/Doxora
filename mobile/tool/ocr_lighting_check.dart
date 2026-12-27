// Says, for each picture of a folder, whether the app would flatten its background
// before reading it (needsFlatBackground), with the measured ratio. Developer tool.
//   dart run tool/ocr_lighting_check.dart <dir of pictures>
import 'dart:io';
import 'dart:typed_data';

import 'package:document_app/core/ocr/ocr_engine.dart';
import 'package:document_app/core/ocr/page_lighting.dart';
import 'package:image/image.dart' as img;

void main(List<String> a) {
  final files =
      Directory(a[0])
          .listSync()
          .whereType<File>()
          .where((f) => f.path.endsWith('.jpg') || f.path.endsWith('.png'))
          .toList()
        ..sort((x, y) => x.path.compareTo(y.path));
  for (final f in files) {
    final decoded = img.decodeImage(f.readAsBytesSync());
    if (decoded == null) continue;
    final gray = img.grayscale(decoded);
    final bytes = Uint8List.fromList([for (final p in gray) p.r.toInt()]);
    final image = OcrImage(gray: bytes, width: gray.width, height: gray.height);
    stdout.writeln(
      '${f.uri.pathSegments.last.padRight(30)} ratio ${pageLightingRatio(image).toStringAsFixed(2)}  ${needsFlatBackground(image) ? 'FLATTEN' : 'as is'}',
    );
  }
}
