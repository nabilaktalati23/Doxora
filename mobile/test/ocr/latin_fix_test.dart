// The correction of Arabic words that the engine wrote in Latin letters
// (core/ocr/latin_fix.dart), on layouts built by hand, and the way the engine
// wrapper asks for the second reading (core/ocr/tesseract_engine.dart).
import 'dart:async';

import 'package:document_app/core/ocr/latin_fix.dart';
import 'package:document_app/core/ocr/ocr_engine.dart';
import 'package:document_app/core/ocr/ocr_layout.dart';
import 'package:document_app/core/ocr/tesseract_engine.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

OcrWord w(String text, int left, int right, double conf, {int top = 100}) =>
    OcrWord(text, OcrBox(left, top, right, top + 40), conf);

OcrLayout layoutOf(List<List<OcrWord>> lines) => OcrLayout(
  width: 1000,
  height: 1000,
  blocks: [
    for (final words in lines)
      OcrBlockLayout(
        box: words.map((e) => e.box).reduce((a, b) => a.union(b)),
        paragraphs: [
          OcrParagraphLayout(
            box: words.map((e) => e.box).reduce((a, b) => a.union(b)),
            lines: [
              OcrLine(
                words: words,
                box: words.map((e) => e.box).reduce((a, b) => a.union(b)),
                size: 30,
              ),
            ],
          ),
        ],
      ),
  ],
);

List<String> texts(OcrLayout l) => [for (final line in l.lines) line.text];

void main() {
  group('which pages need a second reading', () {
    test('an Arabic line with a Latin word the engine doubts', () {
      final page = layoutOf([
        [
          w('كان', 800, 880, 90),
          w('Ips', 700, 780, 20),
          w('جميلا', 600, 690, 88),
        ],
      ]);
      expect(LatinFix.isNeeded(page), isTrue);
    });

    test(
      'not a line of Arabic only, not an English line, not a sure Latin word',
      () {
        expect(
          LatinFix.isNeeded(
            layoutOf([
              [w('كان', 800, 880, 90), w('جميلا', 700, 790, 88)],
            ]),
          ),
          isFalse,
        );
        expect(
          LatinFix.isNeeded(
            layoutOf([
              [w('hello', 100, 200, 30), w('world', 210, 300, 25)],
            ]),
          ),
          isFalse,
          reason: 'a doubted word in an English line is not an Arabic word',
        );
        expect(
          LatinFix.isNeeded(
            layoutOf([
              [w('كان', 800, 880, 90), w('DHL', 700, 780, 94)],
            ]),
          ),
          isFalse,
        );
      },
    );
  });

  group('the correction', () {
    final first = layoutOf([
      [
        w('كان', 800, 880, 90),
        w('Ips', 700, 780, 20), // an Arabic word read as Latin letters
        w('جميلا', 600, 690, 88),
      ],
      [
        w('زوروا', 800, 880, 90, top: 200),
        w('www.shop.com', 600, 790, 74, top: 200),
      ],
      [w('سطر', 800, 880, 90, top: 300), w('عادي', 700, 790, 90, top: 300)],
    ]);
    final second = layoutOf([
      [
        w('كان', 800, 880, 80),
        w('شهراً', 700, 780, 60),
        w('جميلا', 600, 690, 80),
      ],
      [
        w('زوروا', 800, 880, 80, top: 200),
        w('ااا', 600, 790, 8, top: 200), // nothing it can say about an address
      ],
      [w('سطر', 800, 880, 10, top: 300), w('xxx', 700, 790, 10, top: 300)],
    ]);
    final merged = LatinFix.merge(first, second);

    test('a doubted Latin word becomes what the second reading read there', () {
      expect(texts(merged).first, contains('شهراً'));
      expect(texts(merged).first, isNot(contains('Ips')));
    });

    test('a genuine Latin word the second reading cannot match is kept', () {
      expect(texts(merged)[1], contains('www.shop.com'));
      expect(texts(merged)[1], isNot(contains('ااا')));
    });

    test('a line without a doubted word is the first reading, untouched', () {
      expect(texts(merged)[2], 'سطر عادي');
    });

    test('nothing to fix gives the very same layout', () {
      final clean = layoutOf([
        [w('كان', 800, 880, 90), w('جميلا', 700, 790, 88)],
      ]);
      expect(identical(LatinFix.merge(clean, second), clean), isTrue);
    });

    test('a line the second reading lost is not replaced by less', () {
      final lost = layoutOf([
        [w('x', 100, 120, 5)],
      ]);
      final once = LatinFix.merge(first, lost);
      expect(texts(once).first, contains('Ips'));
    });
  });

  group('lines, not places, are matched', () {
    // Seen on a scanned book (r_ar_qutb71): the box of a doubted line reaches over
    // the row under it, and the words of both rows were mixed into one line and
    // then read a second time in their own line.
    OcrLine line(List<OcrWord> words, {OcrBox? box}) => OcrLine(
      words: words,
      box: box ?? words.map((e) => e.box).reduce((a, b) => a.union(b)),
      size: 30,
    );
    OcrLayout page(List<OcrLine> lines) => OcrLayout(
      width: 1000,
      height: 1000,
      blocks: [
        OcrBlockLayout(
          box: lines.map((l) => l.box).reduce((a, b) => a.union(b)),
          paragraphs: [
            OcrParagraphLayout(
              lines: lines,
              box: lines.map((l) => l.box).reduce((a, b) => a.union(b)),
            ),
          ],
        ),
      ],
    );

    test(
      'a line whose box covers two rows does not take the words of both',
      () {
        final first = page([
          line([
            w('وتأخذ', 800, 880, 90),
            w('bad', 700, 780, 20),
          ], box: const OcrBox(600, 100, 880, 190)),
          line([
            w('عواقبها', 800, 880, 88, top: 148),
            w('طوعا', 700, 780, 86, top: 148),
          ]),
        ]);
        final second = page([
          line([w('وتأخذ', 800, 880, 85), w('على', 700, 780, 70)]),
          line([
            w('عواقبها', 800, 880, 84, top: 148),
            w('طوعا', 700, 780, 80, top: 148),
          ]),
        ]);
        final merged = LatinFix.merge(first, second);
        final all = [
          for (final l in merged.lines)
            for (final word in l.words) word.text,
        ];
        expect(all, unorderedEquals(['وتأخذ', 'على', 'عواقبها', 'طوعا']));
        expect(merged.lines.first.text, isNot(contains('عواقبها')));
      },
    );

    test('a line of doubted Latin letters alone becomes the Arabic there', () {
      // The figures of a table row, read as `eo tt ry` (h_ar_rep25).
      final first = page([
        line([w('السابعة', 800, 880, 90), w('Le', 700, 780, 30)]),
        line([
          w('eo', 700, 740, 31, top: 200),
          w('tt', 600, 640, 28, top: 200),
        ]),
      ]);
      final second = page([
        line([w('السابعة', 800, 880, 88), w('١٨', 700, 780, 80)]),
        line([
          w('٥٥', 700, 740, 70, top: 200),
          w('٤٤', 600, 640, 72, top: 200),
        ]),
      ]);
      expect(texts(LatinFix.merge(first, second)), ['السابعة ١٨', '٥٥ ٤٤']);
    });

    test('a real line of English on an Arabic page is kept whole', () {
      final first = page([
        line([w('كان', 800, 880, 90), w('Ips', 700, 780, 20)]),
        line([
          w('Bury,', 100, 180, 91, top: 200),
          w('Byzantine', 190, 330, 72, top: 200),
          w('Texts,', 340, 420, 88, top: 200),
          w('1868', 430, 500, 93, top: 200),
        ]),
      ]);
      final second = page([
        line([w('كان', 800, 880, 88), w('شهرا', 700, 780, 75)]),
        line([
          w('لاا', 100, 180, 5, top: 200),
          w('م', 190, 330, 12, top: 200),
          w('1868', 430, 500, 90, top: 200),
        ]),
      ]);
      expect(texts(LatinFix.merge(first, second)), [
        'كان شهرا',
        'Bury, Byzantine Texts, 1868',
      ]);
    });

    test('nothing the first reading had is lost when the second missed it', () {
      final first = page([
        line([w('كان', 800, 880, 90), w('Ips', 700, 780, 20)]),
        line([
          w('آخر', 800, 880, 90, top: 400),
          w('سطر', 700, 780, 90, top: 400),
        ]),
      ]);
      final second = page([
        line([w('كان', 800, 880, 88), w('شهرا', 700, 780, 75)]),
      ]);
      expect(texts(LatinFix.merge(first, second)), ['كان شهرا', 'آخر سطر']);
    });
  });

  group('the engine wrapper asks for the second reading', () {
    TestWidgetsFlutterBinding.ensureInitialized();
    const channel = MethodChannel('com.doxora.app/ocr');
    late List<Map<Object?, Object?>> calls;

    String hocr(String words) =>
        """
<div class='ocr_page' title='image "x"; bbox 0 0 1000 1000; ppageno 0'>
 <div class='ocr_carea' title="bbox 600 100 880 140">
  <p class='ocr_par' lang='ara' title="bbox 600 100 880 140">
   <span class='ocr_line' title="bbox 600 100 880 140; baseline 0 0; x_size 28">$words</span>
  </p>
 </div>
</div>""";

    String word(String text, int l, int r, int conf) =>
        "<span class='ocrx_word' title='bbox $l 100 $r 140; x_wconf $conf'>$text</span>";

    final image = OcrImage(
      gray: Uint8List(1000 * 1000),
      width: 1000,
      height: 1000,
    );

    void answer(
      Map<String, Object?> Function(Map<Object?, Object?> call) reply,
    ) {
      calls = [];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            if (call.method != 'recognize') return null;
            final args = Map<Object?, Object?>.of(call.arguments as Map);
            calls.add(args);
            return reply(args);
          });
    }

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
    });

    final firstHocr = hocr(
      word('كان', 800, 880, 90) +
          word('Ips', 700, 780, 20) +
          word('جميلا', 600, 690, 88),
    );
    final secondHocr = hocr(
      word('كان', 800, 880, 80) +
          word('شهراً', 700, 780, 60) +
          word('جميلا', 600, 690, 80),
    );

    test(
      'Arabic with English and a doubted word: a second reading, merged',
      () async {
        answer(
          (args) => args['noLatin'] == true
              ? {'text': 'second', 'confidence': 70.0, 'hocr': secondHocr}
              : {
                  'text': 'كان Ips جميلا',
                  'confidence': 60.0,
                  'hocr': firstHocr,
                },
        );
        final result = await const TesseractEngine().recognize(image, {
          OcrLanguage.arabic,
          OcrLanguage.english,
        });
        expect(calls, hasLength(2));
        expect(calls.last['noLatin'], true);
        // The text as the engine wrote it stays; the layout has the correction.
        expect(result.text, 'كان Ips جميلا');
        expect(result.layout!.lines.first.text, contains('شهراً'));
      },
    );

    test('Arabic alone has no Latin letters to forbid: one reading', () async {
      answer((args) => {'text': 'x', 'confidence': 60.0, 'hocr': firstHocr});
      await const TesseractEngine().recognize(image, {OcrLanguage.arabic});
      expect(calls, hasLength(1));
    });

    test('nothing doubted: one reading', () async {
      final sure = hocr(word('كان', 800, 880, 90) + word('DHL', 700, 780, 95));
      answer((args) => {'text': 'x', 'confidence': 90.0, 'hocr': sure});
      await const TesseractEngine().recognize(image, {
        OcrLanguage.arabic,
        OcrLanguage.english,
      });
      expect(calls, hasLength(1));
    });

    test('a second reading that fails leaves the first one', () async {
      answer((args) {
        if (args['noLatin'] == true) {
          throw PlatformException(code: 'ocr_failed');
        }
        return {'text': 'x', 'confidence': 60.0, 'hocr': firstHocr};
      });
      final result = await const TesseractEngine().recognize(image, {
        OcrLanguage.arabic,
        OcrLanguage.english,
      });
      expect(result.layout!.lines.first.text, contains('Ips'));
    });

    test('a cancel is not swallowed', () async {
      answer((args) {
        if (args['noLatin'] == true) {
          throw PlatformException(code: 'cancelled');
        }
        return {'text': 'x', 'confidence': 60.0, 'hocr': firstHocr};
      });
      await expectLater(
        const TesseractEngine().recognize(image, {
          OcrLanguage.arabic,
          OcrLanguage.english,
        }),
        throwsA(
          isA<OcrException>().having(
            (e) => e.code,
            'code',
            OcrErrorCode.cancelled,
          ),
        ),
      );
    });

    test('a cancel between the two readings stops before the second', () async {
      answer((args) {
        // The cancel arrives while the first reading is being answered.
        if (args['noLatin'] != true) {
          unawaited(const TesseractEngine().cancel());
        }
        return {'text': 'x', 'confidence': 60.0, 'hocr': firstHocr};
      });
      await expectLater(
        const TesseractEngine().recognize(image, {
          OcrLanguage.arabic,
          OcrLanguage.english,
        }),
        throwsA(isA<OcrException>()),
      );
      expect(calls.where((c) => c['noLatin'] == true), isEmpty);
    });
  });
}
