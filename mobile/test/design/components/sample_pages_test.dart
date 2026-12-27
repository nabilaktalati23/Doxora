// The made-up document pictures of the preview sheet (tool/sample_pages.dart),
// and how DoxoraDocumentThumbnail shows them: their size and format, the side
// the text of an English and an Arabic page hangs from, and that a thumbnail
// crops a page without squeezing or stretching it, in light and dark.
import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:document_app/core/design/components/doxora_document_thumbnail.dart';
import 'package:document_app/core/design/tokens.g.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../tool/sample_pages.dart';
import 'harness.dart';

/// The typeface of the app, so the pages are drawn with real letters (a test
/// draws every text as blocks unless a font is loaded).
Future<void> _loadFont() async {
  final loader = FontLoader('Readex Pro');
  for (final weight in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
    final bytes = File('assets/fonts/ReadexPro-$weight.ttf').readAsBytesSync();
    loader.addFont(Future.value(ByteData.sublistView(bytes)));
  }
  await loader.load();
}

/// Waits until [provider] has decoded, so a thumbnail shows it at once.
Future<void> _decoded(WidgetTester tester, ImageProvider provider) async {
  await tester.runAsync(() {
    final done = Completer<void>();
    provider
        .resolve(ImageConfiguration.empty)
        .addListener(
          ImageStreamListener(
            (_, _) => done.complete(),
            onError: (error, _) => done.completeError(error),
          ),
        );
    return done.future;
  });
}

Future<SamplePages> _pages(WidgetTester tester) async {
  final pages = (await tester.runAsync(renderSamplePages))!;
  for (final page in pages.all) {
    await _decoded(tester, page.provider);
  }
  return pages;
}

/// How far to the side the dark ink of [page] lies in its body text, as a
/// share of the width: 0 at the left edge, 1 at the right, and the leftmost and
/// rightmost ink.
Future<({double centre, double left, double right})> _ink(
  WidgetTester tester,
  SamplePage page,
) async {
  final data = (await tester.runAsync(
    () => page.image.toByteData(format: ui.ImageByteFormat.rawRgba),
  ))!;
  final w = page.image.width;
  var sum = 0, count = 0, left = w, right = 0;
  for (var y = 110; y < 420; y++) {
    for (var x = 0; x < w; x++) {
      final i = (y * w + x) * 4;
      final dark =
          data.getUint8(i) + data.getUint8(i + 1) + data.getUint8(i + 2) < 360;
      if (dark) {
        sum += x;
        count++;
        if (x < left) left = x;
        if (x > right) right = x;
      }
    }
  }
  return (centre: sum / count / w, left: left / w, right: right / w);
}

Widget _thumb(SamplePage page) => Align(
  alignment: Alignment.topLeft,
  child: DoxoraDocumentThumbnail.image(page.provider),
);

const _inside = Rect.fromLTWH(1, 1, 46, 62);

void main() {
  setUpAll(_loadFont);

  group('the pictures', () {
    testWidgets('four pages, none of them the shape of a thumbnail', (
      tester,
    ) async {
      final pages = await _pages(tester);
      expect(pages.all, hasLength(4));
      for (final page in [pages.english, pages.invoice, pages.arabic]) {
        expect(
          Size(page.image.width.toDouble(), page.image.height.toDouble()),
          samplePortrait,
        );
      }
      expect(
        Size(
          pages.receipt.image.width.toDouble(),
          pages.receipt.image.height.toDouble(),
        ),
        sampleLandscape,
      );
      // Not 3 by 4, so every thumbnail has to crop.
      for (final page in pages.all) {
        final shape = page.image.width / page.image.height;
        expect(
          (shape - DoxoraSizes.docThumbW / DoxoraSizes.docThumbH).abs(),
          greaterThan(0.03),
        );
      }
    });

    testWidgets('each is a real PNG that the engine decodes', (tester) async {
      final pages = await _pages(tester);
      for (final page in pages.all) {
        final bytes = page.provider.bytes;
        expect(bytes.sublist(0, 8), [137, 80, 78, 71, 13, 10, 26, 10]);
        expect(bytes.length, greaterThan(1000));
      }
    });

    testWidgets(
      'the English text hangs from the left, the Arabic from the right',
      (tester) async {
        final pages = await _pages(tester);
        final en = await _ink(tester, pages.english);
        final ar = await _ink(tester, pages.arabic);
        // The margin is 36 of 420: the first and last ink touch it.
        expect(en.left, closeTo(36 / 420, 0.03));
        expect(ar.right, closeTo(1 - 36 / 420, 0.03));
        // The text lies more on its own side of the page.
        expect(en.centre, lessThan(0.45));
        expect(ar.centre, greaterThan(0.55));
        expect(ar.centre, greaterThan(en.centre + 0.1));
      },
    );

    testWidgets('the Arabic page is drawn with Arabic letters, not blocks', (
      tester,
    ) async {
      final pages = await _pages(tester);
      // With blocks every letter would fill a square; real letters leave the
      // body of the page mostly paper. Count the share of ink in the text area.
      final data = (await tester.runAsync(
        () => pages.arabic.image.toByteData(format: ui.ImageByteFormat.rawRgba),
      ))!;
      var ink = 0, total = 0;
      for (var y = 110; y < 400; y++) {
        for (var x = 36; x < 384; x++) {
          final i = (y * 420 + x) * 4;
          total++;
          if (data.getUint8(i) < 120) ink++;
        }
      }
      expect(ink / total, lessThan(0.2));
      expect(ink / total, greaterThan(0.01));
    });
  });

  for (final mode in Brightness.values) {
    group('in a thumbnail (${mode.name})', () {
      testWidgets('48 by 64 dp, and the page is shown in it', (tester) async {
        final pages = await _pages(tester);
        for (final page in pages.all) {
          await pumpThemed(tester, _thumb(page), mode: mode, width: 64);
          expect(
            tester.getSize(find.byType(DoxoraDocumentThumbnail)),
            const Size(DoxoraSizes.docThumbW, DoxoraSizes.docThumbH),
            reason: page.name,
          );
          expect(find.byType(Image), findsOneWidget);
          expect(tester.widget<Image>(find.byType(Image)).image, page.provider);
        }
      });

      testWidgets('a portrait page is cropped from the top, edge to edge', (
        tester,
      ) async {
        final pages = await _pages(tester);
        final shot = await shoot(
          tester,
          _thumb(pages.invoice),
          mode: mode,
          width: 64,
        );
        // The petrol band of the invoice sits against the top of the sheet and
        // runs the whole width: nothing is cut from the top or the sides.
        final band = shot.boundsOf(
          DoxoraPalette.petrol700,
          tolerance: 18,
          within: _inside,
        )!;
        expect(band.left, lessThan(2));
        expect(band.right, greaterThan(46));
        expect(band.top, lessThan(2));
        // It is 96 of the 420 px wide page: 96 * 48 / 420 = 11 dp, less the
        // hairline of the outline.
        expect(band.height, closeTo(10, 1.5));
      });

      testWidgets('a wide page shows its middle, and keeps its shapes', (
        tester,
      ) async {
        final pages = await _pages(tester);
        final shot = await shoot(
          tester,
          _thumb(pages.receipt),
          mode: mode,
          width: 64,
        );
        // The petrol strip at the left of the receipt is outside the crop.
        final strip = shot.boundsOf(
          DoxoraPalette.petrol700,
          tolerance: 18,
          within: _inside,
        );
        expect(strip == null || strip.width < 1, isTrue, reason: '$strip');
        // A circle of 120 px and a square of 120 px, at 64 / 420 of a dp per px:
        // the same size across and down means nothing was squeezed or stretched.
        const scale = DoxoraSizes.docThumbH / 420;
        final circle = shot.boundsOf(
          DoxoraPalette.petrol300,
          tolerance: 22,
          within: _inside,
        )!;
        final square = shot.boundsOf(
          DoxoraPalette.marker500,
          tolerance: 22,
          within: _inside,
        )!;
        for (final (name, box) in [('circle', circle), ('square', square)]) {
          expect(box.width, closeTo(120 * scale, 1.5), reason: name);
          expect(box.height, closeTo(120 * scale, 1.5), reason: name);
          expect((box.width - box.height).abs(), lessThan(1), reason: name);
        }
        // Their places: the middle 315 px of the page, from x = 139.5, from the
        // top.
        expect(circle.center.dx, closeTo((297 - 70 - 139.5) * scale, 1.5));
        expect(square.center.dx, closeTo((297 + 70 - 139.5) * scale, 1.5));
        expect(circle.center.dy, closeTo(230 * scale, 1.5));
      });

      testWidgets('the white of the page is the paper, dimmed in dark', (
        tester,
      ) async {
        final pages = await _pages(tester);
        final shot = await shoot(
          tester,
          _thumb(pages.english),
          mode: mode,
          width: 64,
        );
        // The bottom margin of the letter is plain paper.
        final paper = shot.colorAt(24, 61);
        if (mode == Brightness.light) {
          expect(paper, DoxoraPalette.neutral0);
        } else {
          expect(paper, isNot(DoxoraPalette.neutral0));
          expect(paper.r, greaterThan(0.85));
        }
      });
    });
  }

  testWidgets('right to left does not turn a page round', (tester) async {
    final pages = await _pages(tester);
    // Where the heading of the page lies in the thumbnail, across: the English
    // one is at the left of its page, the Arabic one at the right, whatever the
    // language of the app around the thumbnail.
    Future<double> heading(SamplePage page, Locale locale) async {
      final shot = await shoot(tester, _thumb(page), locale: locale, width: 64);
      var sum = 0.0, count = 0;
      for (var y = 4.0; y < 9; y += 0.25) {
        for (var x = 2.0; x < 46; x += 0.25) {
          final c = shot.colorAt(x, y);
          if (c.r + c.g + c.b < 3 * 0.8) {
            sum += x;
            count++;
          }
        }
      }
      expect(count, greaterThan(20), reason: '${page.name} heading');
      return sum / count;
    }

    for (final locale in const [Locale('en'), Locale('ar')]) {
      expect(await heading(pages.english, locale), lessThan(22));
      expect(await heading(pages.arabic, locale), greaterThan(26));
    }
  });
}
