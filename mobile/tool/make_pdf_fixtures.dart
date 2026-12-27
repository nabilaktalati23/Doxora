// Makes the PDFs the viewer is tried on (P8-T3), with the app's own PDF engine,
// in the folder given as the only argument:
//   dart run tool/make_pdf_fixtures.dart <folder>
// scan12: 12 pages of 1,654 x 2,339 (an A4 sheet at 200 dpi); big50: 50 pages of
// noise, about 170 MB; pages200: 200 pages of one picture, turned in turn by
// 0, 90, 180 and 270 degrees; damaged: a PDF cut short; notpdf: a text file that
// is called .pdf. Nothing here touches the app or its documents.
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:document_app/core/pdf/file_pdf_engine.dart';
import 'package:document_app/core/pdf/pdf_engine.dart';
import 'package:image/image.dart' as img;

Uint8List _page(int seed, int width, int height, {double density = 0.03}) {
  final random = math.Random(seed);
  final image = img.Image(width: width, height: height);
  img.fill(image, color: img.ColorRgb8(250, 249, 245));
  // Lines of "text": short dark strokes along rows.
  for (var row = 120; row < height - 120; row += 34) {
    var x = 100;
    while (x < width - 100) {
      final w = 20 + random.nextInt(90);
      if (random.nextDouble() < 0.85) {
        for (var dy = 0; dy < 14; dy++) {
          for (var dx = 0; dx < w && x + dx < width - 100; dx++) {
            if (random.nextDouble() < 0.7) {
              image.setPixelRgb(x + dx, row + dy, 30, 30, 35);
            }
          }
        }
      }
      x += w + 14;
    }
  }
  for (final p in image) {
    if (random.nextDouble() < density) {
      final v = random.nextInt(256);
      p.setRgb(v, v, v);
    }
  }
  return Uint8List.fromList(img.encodeJpg(image, quality: 85));
}

Uint8List _noise(int width, int height, int seed) {
  final random = math.Random(seed);
  final image = img.Image(width: width, height: height);
  for (final p in image) {
    p.setRgb(random.nextInt(256), random.nextInt(256), random.nextInt(256));
  }
  return Uint8List.fromList(img.encodeJpg(image, quality: 90));
}

Future<void> main(List<String> args) async {
  final folder = Directory(args.single)..createSync(recursive: true);
  const engine = FilePdfEngine();
  String at(String name) => '${folder.path}/$name';

  final jpgs = Directory(at('_jpg'))..createSync();
  String jpeg(String name, Uint8List bytes) =>
      (File('${jpgs.path}/$name')..writeAsBytesSync(bytes)).path;

  final scan = [
    for (var i = 0; i < 12; i++) jpeg('s$i.jpg', _page(i, 1654, 2339)),
  ];
  await engine.imagesToPdf(
    PdfJob(
      pages: [for (final p in scan) PdfPageInput(path: p)],
      outputPath: at('b_scan12.pdf'),
      title: 'Tarama on iki sayfa — اثنتا عشرة صفحة',
    ),
  );

  final noise = jpeg('noise.jpg', _noise(1600, 1200, 5));
  await engine.imagesToPdf(
    PdfJob(
      pages: [for (var i = 0; i < 50; i++) PdfPageInput(path: noise)],
      outputPath: at('c_big50.pdf'),
    ),
  );

  final one = jpeg('one.jpg', _page(99, 1240, 1754));
  await engine.imagesToPdf(
    PdfJob(
      pages: [
        for (var i = 0; i < 200; i++)
          PdfPageInput(path: one, rotation: (i % 4) * 90),
      ],
      outputPath: at('d_pages200.pdf'),
    ),
  );

  final source = File(at('b_scan12.pdf')).readAsBytesSync();
  File(at('f_damaged.pdf'))
      .writeAsBytesSync(Uint8List.sublistView(source, 0, source.length ~/ 3));
  File(at('g_notpdf.pdf')).writeAsStringSync('this is not a PDF\n');
  jpgs.deleteSync(recursive: true);
  stdout.writeln('done: ${folder.path}');
}
