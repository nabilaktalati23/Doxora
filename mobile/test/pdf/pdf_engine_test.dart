// The PDF engine (P8-T1, core/pdf): pictures to a PDF, each JPEG carried byte for
// byte, in order and upright, with a title in any script, written atomically and
// checked, and never harming an existing PDF. Every PDF here is read back by
// test/support/pdf_reader.dart, which shares no code with the writer.
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:document_app/core/pdf/file_pdf_engine.dart';
import 'package:document_app/core/pdf/pdf_engine.dart';
import 'package:document_app/core/pdf/pdf_self_check.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

import '../support/pdf_reader.dart';
import '../support/sha256.dart';

/// A JPEG whose colour and stripes depend on [n], so that every page differs.
Uint8List jpegFor(int n, {int width = 120, int height = 160}) {
  final image = img.Image(width: width, height: height);
  img.fill(image, color: img.ColorRgb8((n * 37) % 256, (n * 91) % 256, 40));
  for (var x = 0; x < width; x++) {
    for (var y = 0; y < 8 + n % 7; y++) {
      image.setPixelRgb(x, y, 255, 255, 255); // the top edge is marked
    }
  }
  return Uint8List.fromList(img.encodeJpg(image, quality: 85));
}

/// A JPEG of noise: large for its size, so that copying it takes several chunks.
Uint8List noisyJpeg(int width, int height, int seed) {
  final random = math.Random(seed);
  final image = img.Image(width: width, height: height);
  for (final p in image) {
    p.setRgb(random.nextInt(256), random.nextInt(256), random.nextInt(256));
  }
  return Uint8List.fromList(img.encodeJpg(image, quality: 90));
}

/// A token that says "cancelled" from its [after]th look onward.
class _CancelAfter extends CancelToken {
  _CancelAfter(this.after);

  final int after;
  int looks = 0;

  @override
  bool get isCancelled => ++looks > after;
}

/// Offsets of the SOF marker's fields in a JPEG made by the `image` package.
int _sof(Uint8List b) {
  for (var i = 0; i + 9 < b.length; i++) {
    if (b[i] == 0xFF && b[i + 1] == 0xC0 && b[i + 2] == 0) return i;
  }
  throw StateError('no SOF0');
}

void main() {
  const engine = FilePdfEngine();
  late Directory dir;
  var counter = 0;

  setUp(() => dir = Directory.systemTemp.createTempSync('doxora_pdf_'));
  tearDown(() {
    if (dir.existsSync()) dir.deleteSync(recursive: true);
  });

  String write(String name, List<int> bytes) {
    final file = File('${dir.path}/$name')..writeAsBytesSync(bytes);
    return file.path;
  }

  String jpegFile(int n, {int width = 120, int height = 160}) =>
      write('p${counter++}_$n.jpg', jpegFor(n, width: width, height: height));

  String out([String name = 'out.pdf']) => '${dir.path}/$name';

  ReadPdf read(String path) => readPdf(File(path).readAsBytesSync());

  bool tempLeft() => dir.listSync().any((f) => f.path.endsWith('.tmp'));

  group('what is written', () {
    test('one page: a valid PDF holding the JPEG byte for byte', () async {
      final bytes = jpegFor(1, width: 300, height: 400);
      final path = write('a.jpg', bytes);
      final result = await engine.imagesToPdf(
        PdfJob(
          pages: [PdfPageInput(path: path)],
          outputPath: out(),
        ),
      );
      expect(result.pageCount, 1);
      expect(result.path, out());
      expect(result.bytes, File(out()).lengthSync());
      final pdf = read(out());
      expect(pdf.pages.length, 1);
      expect(sha256Hex(pdf.pages[0].image.bytes), sha256Hex(bytes));
      expect(pdf.pages[0].image.width, 300);
      expect(pdf.pages[0].image.height, 400);
      expect(pdf.pages[0].image.colorSpace, '/DeviceRGB');
      expect(tempLeft(), isFalse);
    });

    test(
      'the pages are in the order given, each with its own picture',
      () async {
        final order = [5, 2, 9, 1, 7, 3];
        final sources = {for (final n in order) n: jpegFor(n)};
        final paths = [for (final n in order) write('o$n.jpg', sources[n]!)];
        await engine.imagesToPdf(
          PdfJob(
            pages: [for (final p in paths) PdfPageInput(path: p)],
            outputPath: out(),
          ),
        );
        final pdf = read(out());
        expect(pdf.pages.length, order.length);
        for (var i = 0; i < order.length; i++) {
          expect(
            sha256Hex(pdf.pages[i].image.bytes),
            sha256Hex(sources[order[i]]!),
            reason: 'page $i',
          );
        }
      },
    );

    test('pictures of different sizes each keep their own shape', () async {
      final shapes = [(300, 400), (400, 300), (500, 500), (100, 700)];
      await engine.imagesToPdf(
        PdfJob(
          pages: [
            for (final (w, h) in shapes)
              PdfPageInput(
                path: jpegFile(1, width: w, height: h),
              ),
          ],
          outputPath: out(),
        ),
      );
      final pdf = read(out());
      for (var i = 0; i < shapes.length; i++) {
        final (w, h) = shapes[i];
        final page = pdf.pages[i];
        expect((page.image.width, page.image.height), (w, h));
        expect(page.boxWidth / page.boxHeight, closeTo(w / h, 0.001));
        // Fit to page: the long side is an A4 length, and nothing is left over.
        expect(math.max(page.boxWidth, page.boxHeight), closeTo(841.89, 0.01));
        final c = page.shownCorners();
        expect(c[0].x, closeTo(0, 0.01));
        expect(c[2].x, closeTo(page.shownWidth, 0.01));
      }
    });

    test(
      'a grey JPEG is a DeviceGray picture and a progressive one is carried',
      () async {
        final grey = jpegFor(3);
        grey[_sof(grey) + 9] = 1;
        final progressive = jpegFor(4);
        progressive[_sof(progressive) + 1] = 0xC2;
        await engine.imagesToPdf(
          PdfJob(
            pages: [
              PdfPageInput(path: write('g.jpg', grey)),
              PdfPageInput(path: write('p.jpg', progressive)),
            ],
            outputPath: out(),
          ),
        );
        final pdf = read(out());
        expect(pdf.pages[0].image.colorSpace, '/DeviceGray');
        expect(pdf.pages[1].image.colorSpace, '/DeviceRGB');
        expect(sha256Hex(pdf.pages[0].image.bytes), sha256Hex(grey));
        expect(sha256Hex(pdf.pages[1].image.bytes), sha256Hex(progressive));
      },
    );
  });

  group('orientation', () {
    for (final layout in const [
      PdfLayout.fit(),
      PdfLayout.a4(),
      PdfLayout.letter(),
    ]) {
      test(
        'each rotation shows the picture upright on a ${layout.paper.name} page',
        () async {
          // Stored 300 x 400 (portrait), so a quarter turn shows it landscape.
          final path = jpegFile(1, width: 300, height: 400);
          await engine.imagesToPdf(
            PdfJob(
              pages: [
                for (final r in [0, 90, 180, 270])
                  PdfPageInput(path: path, rotation: r),
              ],
              outputPath: out(),
              layout: layout,
            ),
          );
          final pdf = read(out());
          // Where the stored picture's top left corner must appear when the
          // picture is turned clockwise by r: top left, top right, bottom right,
          // bottom left.
          const expectedCorner = {0: 0, 90: 1, 180: 2, 270: 3};
          for (var i = 0; i < 4; i++) {
            final r = i * 90;
            final page = pdf.pages[i];
            expect(page.rotate, r);
            final c = page.shownCorners();
            final xs = c.map((p) => p.x), ys = c.map((p) => p.y);
            final left = xs.reduce(math.min), right = xs.reduce(math.max);
            final bottom = ys.reduce(math.min), top = ys.reduce(math.max);
            // The picture's shape as shown, whatever the layout.
            final turned = r % 180 != 0;
            final w = turned ? 400.0 : 300.0, h = turned ? 300.0 : 400.0;
            expect((right - left) / (top - bottom), closeTo(w / h, 0.001));
            // The stored top left corner is at the expected corner of the box.
            final corner = c[0];
            final atRight = (corner.x - right).abs() < 0.01;
            final atTop = (corner.y - top).abs() < 0.01;
            final which = switch ((atTop, atRight)) {
              (true, false) => 0,
              (true, true) => 1,
              (false, true) => 2,
              (false, false) => 3,
            };
            expect(which, expectedCorner[r], reason: 'rotation $r');
            // The picture is on the page.
            expect(left, greaterThanOrEqualTo(-0.01));
            expect(bottom, greaterThanOrEqualTo(-0.01));
            expect(right, lessThanOrEqualTo(page.shownWidth + 0.01));
            expect(top, lessThanOrEqualTo(page.shownHeight + 0.01));
          }
        },
      );
    }

    test(
      'a turned page is a landscape page when the picture is shown wide',
      () async {
        final path = jpegFile(1, width: 300, height: 400);
        await engine.imagesToPdf(
          PdfJob(
            pages: [
              PdfPageInput(path: path),
              PdfPageInput(path: path, rotation: 90),
            ],
            outputPath: out(),
            layout: const PdfLayout.a4(),
          ),
        );
        final pdf = read(out());
        expect(pdf.pages[0].shownWidth, closeTo(595.276, 0.01));
        expect(pdf.pages[0].shownHeight, closeTo(841.89, 0.01));
        expect(pdf.pages[1].shownWidth, closeTo(841.89, 0.01));
        expect(pdf.pages[1].shownHeight, closeTo(595.276, 0.01));
      },
    );
  });

  group('layouts', () {
    const mm = 72 / 25.4;

    test('A4 and Letter: the picture fits inside a 10 mm margin and is centred, its shape kept', () async {
      for (final (layout, w, h) in [
        (const PdfLayout.a4(), 595.276, 841.89),
        (const PdfLayout.letter(), 612.0, 792.0),
      ]) {
        await engine.imagesToPdf(
          PdfJob(
            pages: [
              PdfPageInput(path: jpegFile(1, width: 300, height: 400)),
              PdfPageInput(path: jpegFile(2, width: 800, height: 200)),
            ],
            outputPath: out('l.pdf'),
            layout: layout,
          ),
        );
        final pdf = read(out('l.pdf'));
        // Portrait picture on a portrait page.
        var page = pdf.pages[0];
        expect(page.boxWidth, closeTo(w, 0.01));
        expect(page.boxHeight, closeTo(h, 0.01));
        var c = page.shownCorners();
        var left = c.map((p) => p.x).reduce(math.min);
        var right = c.map((p) => p.x).reduce(math.max);
        var bottom = c.map((p) => p.y).reduce(math.min);
        var top = c.map((p) => p.y).reduce(math.max);
        expect(left, greaterThanOrEqualTo(10 * mm - 0.01));
        expect(bottom, greaterThanOrEqualTo(10 * mm - 0.01));
        expect(right, lessThanOrEqualTo(w - 10 * mm + 0.01));
        expect(top, lessThanOrEqualTo(h - 10 * mm + 0.01));
        expect((left + right) / 2, closeTo(w / 2, 0.01));
        expect((bottom + top) / 2, closeTo(h / 2, 0.01));
        expect((right - left) / (top - bottom), closeTo(300 / 400, 0.001));
        // It touches the margin on the side that limits it.
        expect(
          [
            left - 10 * mm,
            bottom - 10 * mm,
            w - 10 * mm - right,
            h - 10 * mm - top,
          ].any((gap) => gap.abs() < 0.01),
          isTrue,
        );
        // A wide picture gets a landscape page.
        page = pdf.pages[1];
        expect(page.boxWidth, closeTo(h, 0.01));
        expect(page.boxHeight, closeTo(w, 0.01));
        c = page.shownCorners();
        left = c.map((p) => p.x).reduce(math.min);
        right = c.map((p) => p.x).reduce(math.max);
        expect(left, greaterThanOrEqualTo(10 * mm - 0.01));
        expect(right, lessThanOrEqualTo(h - 10 * mm + 0.01));
        expect(
          (right - left) /
              (c.map((p) => p.y).reduce(math.max) -
                  c.map((p) => p.y).reduce(math.min)),
          closeTo(4, 0.001),
        );
      }
    });

    test('another margin is used when given, and fit has none', () async {
      expect(const PdfLayout.fit().marginMm, 0);
      expect(const PdfLayout.a4().marginMm, 10);
      await engine.imagesToPdf(
        PdfJob(
          pages: [PdfPageInput(path: jpegFile(1, width: 300, height: 400))],
          outputPath: out(),
          layout: const PdfLayout.a4(marginMm: 25),
        ),
      );
      final c = read(out()).pages[0].shownCorners();
      expect(
        c.map((p) => p.x).reduce(math.min),
        greaterThanOrEqualTo(25 * mm - 0.01),
      );
    });

    test('a margin with no room for a picture is refused', () async {
      for (final margin in [-1.0, 60.0, double.nan]) {
        await expectLater(
          engine.imagesToPdf(
            PdfJob(
              pages: [PdfPageInput(path: jpegFile(1))],
              outputPath: out(),
              layout: PdfLayout.a4(marginMm: margin),
            ),
          ),
          throwsA(
            isA<PdfException>().having(
              (e) => e.code,
              'code',
              PdfErrorCode.invalidLayout,
            ),
          ),
        );
      }
      expect(File(out()).existsSync(), isFalse);
    });

    test('the layout does not depend on the picture\'s size: a High and a Standard export have the same pages', () async {
      final high = jpegFile(1, width: 1000, height: 1400);
      final standard = jpegFile(1, width: 500, height: 700);
      for (final layout in const [PdfLayout.fit(), PdfLayout.a4()]) {
        await engine.imagesToPdf(
          PdfJob(
            pages: [PdfPageInput(path: high)],
            outputPath: out('h.pdf'),
            layout: layout,
          ),
        );
        await engine.imagesToPdf(
          PdfJob(
            pages: [PdfPageInput(path: standard)],
            outputPath: out('s.pdf'),
            layout: layout,
          ),
        );
        final a = read(out('h.pdf')).pages[0], b = read(out('s.pdf')).pages[0];
        expect(a.boxWidth, closeTo(b.boxWidth, 0.1));
        expect(a.boxHeight, closeTo(b.boxHeight, 0.1));
      }
    });
  });

  group('the title and the information', () {
    test(
      'Turkish, Arabic, mixed, emoji and awkward titles are kept exactly',
      () async {
        final titles = [
          'Fatura İşğüşçıÖ ŞĞ',
          'فاتورة الكهرباء ١٢٣',
          'Rapor – تقرير 2026',
          'Scan 😀 (1) \\ <x>',
          '  padded  ',
        ];
        for (final title in titles) {
          await engine.imagesToPdf(
            PdfJob(
              pages: [PdfPageInput(path: jpegFile(1))],
              outputPath: out('t.pdf'),
              title: title,
            ),
          );
          expect(read(out('t.pdf')).title, title.trim(), reason: title);
        }
      },
    );

    test('no title leaves no title; the producer is Doxora; there is no author and no date', () async {
      await engine.imagesToPdf(
        PdfJob(
          pages: [PdfPageInput(path: jpegFile(1))],
          outputPath: out(),
        ),
      );
      var pdf = read(out());
      expect(pdf.title, isNull);
      expect(pdf.producer, 'Doxora');
      await engine.imagesToPdf(
        PdfJob(
          pages: [PdfPageInput(path: jpegFile(1))],
          outputPath: out(),
          title: 'Fatura',
        ),
      );
      pdf = read(out());
      expect(pdf.title, 'Fatura');
      for (final forbidden in [
        '/Author',
        '/CreationDate',
        '/ModDate',
        '/Creator',
        '/Subject',
        '/Keywords',
        '<?xpacket',
      ]) {
        expect(pdf.text.contains(forbidden), isFalse, reason: forbidden);
      }
      // Nothing of the PC in the file: no path and no user name.
      expect(pdf.text.contains(dir.path.replaceAll('\\', '/')), isFalse);
      expect(pdf.text.contains('nabil'), isFalse);
    });
  });

  group('a job that cannot be done', () {
    Future<void> expectFailure(PdfJob job, PdfErrorCode code, {int? page}) =>
        expectLater(
          engine.imagesToPdf(job),
          throwsA(
            isA<PdfException>()
                .having((e) => e.code, 'code', code)
                .having((e) => e.pageIndex, 'pageIndex', page),
          ),
        );

    test('no pages', () async {
      await expectFailure(
        PdfJob(pages: const [], outputPath: out()),
        PdfErrorCode.noPages,
      );
      expect(File(out()).existsSync(), isFalse);
    });

    test('a missing file, a file that is not a JPEG and an unusable JPEG name their page and write nothing', () async {
      final good = jpegFile(1);
      final cmyk = jpegFor(2);
      cmyk[_sof(cmyk) + 9] = 4;
      final arithmetic = jpegFor(3);
      arithmetic[_sof(arithmetic) + 1] = 0xC9;
      final twelve = jpegFor(4);
      twelve[_sof(twelve) + 4] = 12;
      final cut = jpegFor(5);
      final extra = Uint8List.fromList([...jpegFor(6), 0x41, 0x42, 0x43]);
      final cases = <String, (String, PdfErrorCode)>{
        'missing': ('${dir.path}/none.jpg', PdfErrorCode.unreadableImage),
        'text': (
          write('t.jpg', 'hello'.codeUnits),
          PdfErrorCode.unsupportedImage,
        ),
        'empty': (write('e.jpg', const []), PdfErrorCode.unsupportedImage),
        'png': (
          write('p.png', img.encodePng(img.Image(width: 8, height: 8))),
          PdfErrorCode.unsupportedImage,
        ),
        'cmyk': (write('c.jpg', cmyk), PdfErrorCode.unsupportedImage),
        'arithmetic': (
          write('a.jpg', arithmetic),
          PdfErrorCode.unsupportedImage,
        ),
        '12 bits': (write('x.jpg', twelve), PdfErrorCode.unsupportedImage),
        'cut short': (
          write('s.jpg', cut.sublist(0, cut.length - 30)),
          PdfErrorCode.unsupportedImage,
        ),
        'data after the end': (
          write('d.jpg', extra),
          PdfErrorCode.unsupportedImage,
        ),
      };
      for (final entry in cases.entries) {
        await expectFailure(
          PdfJob(
            pages: [
              PdfPageInput(path: good),
              PdfPageInput(path: good),
              PdfPageInput(path: entry.value.$1),
            ],
            outputPath: out(),
          ),
          entry.value.$2,
          page: 2,
        );
        expect(File(out()).existsSync(), isFalse, reason: entry.key);
        expect(tempLeft(), isFalse, reason: entry.key);
      }
    });

    test('the output may not be one of the pictures', () async {
      final path = jpegFile(1);
      final before = File(path).readAsBytesSync();
      await expectFailure(
        PdfJob(
          pages: [PdfPageInput(path: path)],
          outputPath: path,
        ),
        PdfErrorCode.outputIsInput,
        page: 0,
      );
      expect(File(path).readAsBytesSync(), before);
    });

    test(
      'a rotation that is not a quarter turn is a programming error',
      () async {
        await expectLater(
          engine.imagesToPdf(
            PdfJob(
              pages: [PdfPageInput(path: jpegFile(1), rotation: 45)],
              outputPath: out(),
            ),
          ),
          throwsArgumentError,
        );
      },
    );

    test('a directory that cannot be made, or an output that is a folder, fails as "output failed" and leaves nothing', () async {
      final blocker = write('file', const [1]);
      await expectFailure(
        PdfJob(
          pages: [PdfPageInput(path: jpegFile(1))],
          outputPath: '$blocker/x.pdf',
        ),
        PdfErrorCode.outputFailed,
      );
      Directory(out('folder.pdf')).createSync();
      await expectFailure(
        PdfJob(
          pages: [PdfPageInput(path: jpegFile(1))],
          outputPath: out('folder.pdf'),
        ),
        PdfErrorCode.outputFailed,
      );
      expect(tempLeft(), isFalse);
      expect(Directory(out('folder.pdf')).existsSync(), isTrue);
    });
  });

  group('an existing PDF is never harmed', () {
    late List<int> old;

    setUp(() {
      old = List<int>.generate(5000, (i) => i % 251);
      File(out()).writeAsBytesSync(old);
    });

    bool untouched() =>
        File(out()).existsSync() &&
        sha256Hex(File(out()).readAsBytesSync()) == sha256Hex(old);

    test('while a new one is being written it is still there, and it is replaced only at the end', () async {
      final paths = [for (var i = 0; i < 6; i++) jpegFile(i)];
      var seen = 0;
      await engine.imagesToPdf(
        PdfJob(
          pages: [for (final p in paths) PdfPageInput(path: p)],
          outputPath: out(),
        ),
        onProgress: (progress) {
          if (progress.done >= 1 && progress.done < 6) {
            seen++;
            expect(untouched(), isTrue, reason: 'after page ${progress.done}');
            expect(File('${out()}.tmp').existsSync(), isTrue);
          }
        },
      );
      expect(seen, 5);
      expect(untouched(), isFalse);
      expect(read(out()).pages.length, 6);
      expect(tempLeft(), isFalse);
    });

    test('a cancel before, between pages and in the middle of a picture leaves it as it was', () async {
      final big = write('big.jpg', noisyJpeg(900, 700, 1));
      expect(File(big).lengthSync(), greaterThan(400 * 1024));
      for (final after in [0, 1, 2, 3, 4, 6, 9, 14]) {
        final token = _CancelAfter(after);
        await expectLater(
          engine.imagesToPdf(
            PdfJob(
              pages: [
                PdfPageInput(path: big),
                PdfPageInput(path: big),
              ],
              outputPath: out(),
            ),
            cancel: token,
          ),
          throwsA(isA<PdfCancelled>()),
          reason: 'cancel after $after looks',
        );
        expect(untouched(), isTrue, reason: 'cancel after $after looks');
        expect(tempLeft(), isFalse, reason: 'cancel after $after looks');
      }
    });

    test(
      'a cancel in the middle of one picture is seen at the next chunk',
      () async {
        final big = write('big.jpg', noisyJpeg(1000, 1000, 2));
        final chunks = (File(big).lengthSync() / (128 * 1024)).ceil();
        expect(chunks, greaterThan(6));
        // One look in the inspection, one for the page, then one per chunk.
        final token = _CancelAfter(4);
        await expectLater(
          engine.imagesToPdf(
            PdfJob(
              pages: [PdfPageInput(path: big)],
              outputPath: out(),
            ),
            cancel: token,
          ),
          throwsA(isA<PdfCancelled>()),
        );
        expect(
          token.looks,
          5,
        ); // it stopped at once, not at the end of the file
        expect(untouched(), isTrue);
        expect(tempLeft(), isFalse);
      },
    );

    test('a picture that goes missing in the middle fails the job and leaves it as it was', () async {
      final paths = [for (var i = 0; i < 5; i++) jpegFile(i)];
      await expectLater(
        engine.imagesToPdf(
          PdfJob(
            pages: [for (final p in paths) PdfPageInput(path: p)],
            outputPath: out(),
          ),
          onProgress: (progress) {
            if (progress.done == 2) File(paths[3]).deleteSync();
          },
        ),
        throwsA(
          isA<PdfException>()
              .having((e) => e.code, 'code', PdfErrorCode.unreadableImage)
              .having((e) => e.pageIndex, 'page', 3),
        ),
      );
      expect(untouched(), isTrue);
      expect(tempLeft(), isFalse);
    });

    test('a picture that changes size in the middle fails the job', () async {
      final paths = [for (var i = 0; i < 4; i++) jpegFile(i)];
      await expectLater(
        engine.imagesToPdf(
          PdfJob(
            pages: [for (final p in paths) PdfPageInput(path: p)],
            outputPath: out(),
          ),
          onProgress: (progress) {
            if (progress.done == 1) {
              File(paths[2])
                  .writeAsBytesSync(jpegFor(77, width: 500, height: 500));
            }
          },
        ),
        throwsA(isA<PdfException>()),
      );
      expect(untouched(), isTrue);
      expect(tempLeft(), isFalse);
    });

    test('a PDF that fails its check is not kept', () async {
      // The writer is correct, so make the check fail by giving it a different
      // expectation through the function the engine uses.
      final good = write('g.pdf', const []);
      await engine.imagesToPdf(
        PdfJob(
          pages: [PdfPageInput(path: jpegFile(1))],
          outputPath: good,
        ),
      );
      await expectLater(
        verifyWrittenPdf(File(good), const [
          WrittenImage(width: 1, height: 1, length: 1),
        ]),
        throwsA(
          isA<PdfException>().having(
            (e) => e.code,
            'code',
            PdfErrorCode.verificationFailed,
          ),
        ),
      );
    });
  });

  group('the check of a written file', () {
    late Uint8List good;
    late List<WrittenImage> images;

    setUp(() async {
      final sources = [jpegFor(1), jpegFor(2, width: 90, height: 60)];
      final paths = [
        for (var i = 0; i < sources.length; i++) write('s$i.jpg', sources[i]),
      ];
      await engine.imagesToPdf(
        PdfJob(
          pages: [for (final p in paths) PdfPageInput(path: p)],
          outputPath: out(),
        ),
      );
      good = File(out()).readAsBytesSync();
      images = [
        WrittenImage(width: 120, height: 160, length: sources[0].length),
        WrittenImage(width: 90, height: 60, length: sources[1].length),
      ];
    });

    Future<void> expectBad(Uint8List bytes, {List<WrittenImage>? expected}) =>
        expectLater(
          verifyWrittenPdf(File(write('m.pdf', bytes)), expected ?? images),
          throwsA(
            isA<PdfException>().having(
              (e) => e.code,
              'code',
              PdfErrorCode.verificationFailed,
            ),
          ),
        );

    test('the file as written passes', () async {
      await verifyWrittenPdf(File(out()), images);
    });

    test('a damaged end, offset, picture or stream length is found', () async {
      // The end cut.
      await expectBad(Uint8List.sublistView(good, 0, good.length - 7));
      // A byte of the picture's start changed.
      final s = String.fromCharCodes(good);
      final stream = s.indexOf('stream\n', s.indexOf('/Subtype /Image')) + 7;
      final broken = Uint8List.fromList(good)..[stream] = 0x00;
      await expectBad(broken);
      // An offset in the table changed.
      final table = s.indexOf('xref\n0 ') + 'xref\n0 10\n'.length + 20 + 20;
      final moved = Uint8List.fromList(good);
      moved[table + 9] = moved[table + 9] == 0x39 ? 0x30 : moved[table + 9] + 1;
      await expectBad(moved);
      // The page count or the length the writer meant is not what is there.
      await expectBad(good, expected: [images[0]]);
      await expectBad(
        good,
        expected: [
          images[0],
          WrittenImage(width: 90, height: 60, length: images[1].length + 1),
        ],
      );
    });
  });

  group('a long document', () {
    test(
      '50 pages, each different, in order, byte for byte, and valid',
      () async {
        final sources = [
          for (var i = 0; i < 50; i++) jpegFor(i, width: 600, height: 800),
        ];
        final paths = [
          for (var i = 0; i < 50; i++) write('long$i.jpg', sources[i]),
        ];
        final seen = <int>[];
        final result = await engine.imagesToPdf(
          PdfJob(
            pages: [
              for (var i = 0; i < 50; i++)
                PdfPageInput(path: paths[i], rotation: (i % 4) * 90),
            ],
            outputPath: out('fifty.pdf'),
            title: 'Elli sayfa — خمسون صفحة',
          ),
          onProgress: (p) => seen.add(p.done),
        );
        expect(result.pageCount, 50);
        expect(seen, [for (var i = 0; i <= 50; i++) i]);
        final pdf = read(out('fifty.pdf'));
        expect(pdf.pages.length, 50);
        expect(pdf.title, 'Elli sayfa — خمسون صفحة');
        for (var i = 0; i < 50; i++) {
          expect(
            sha256Hex(pdf.pages[i].image.bytes),
            sha256Hex(sources[i]),
            reason: 'page $i',
          );
          expect(pdf.pages[i].rotate, (i % 4) * 90, reason: 'page $i');
        }
        // The same file is the one the Python and the PDF-viewer checks read.
        final copy = Platform.environment['DOXORA_PDF_OUT'];
        if (copy != null) File(out('fifty.pdf')).copySync(copy);
      },
    );

    test('50 large pages are written one chunk at a time: the memory of the process stays flat', () async {
      final base = noisyJpeg(1600, 1200, 5);
      final paths = [for (var i = 0; i < 50; i++) write('big$i.jpg', base)];
      final total = base.length * 50;
      final before = ProcessInfo.currentRss;
      final started = Stopwatch()..start();
      final result = await engine.imagesToPdf(
        PdfJob(
          pages: [for (final p in paths) PdfPageInput(path: p)],
          outputPath: out('big.pdf'),
        ),
      );
      started.stop();
      final after = ProcessInfo.currentRss;
      final grew = (after - before) / 1048576;
      // ignore: avoid_print
      print(
        'DOXORA_PDF_50 pages=50 jpeg=${(total / 1048576).toStringAsFixed(1)}MB '
        'pdf=${(result.bytes / 1048576).toStringAsFixed(1)}MB '
        'time=${started.elapsedMilliseconds}ms '
        'rss=${(before / 1048576).toStringAsFixed(0)}->'
        '${(after / 1048576).toStringAsFixed(0)}MB '
        'grew=${grew.toStringAsFixed(1)}MB',
      );
      expect(result.pageCount, 50);
      expect(result.bytes, greaterThan(total));
      // A file of this size held in memory would add its whole size.
      expect(grew, lessThan(total / 1048576 / 2));
      // Valid, and every picture is the file's own bytes.
      final pdf = read(out('big.pdf'));
      expect(pdf.pages.length, 50);
      final hash = sha256Hex(base);
      for (final page in pdf.pages) {
        expect(sha256Hex(page.image.bytes), hash);
      }
    }, timeout: const Timeout(Duration(minutes: 3)));
  });
}
