// The reading of hOCR and the layout analysis, on layouts built by hand (the
// shape of what Tesseract gives) so that every rule is checked in isolation. The
// accuracy on real pages is measured separately (tool/ocr_layout_eval.dart).
import 'package:document_app/core/ocr/hocr_parser.dart';
import 'package:document_app/core/ocr/layout_analyzer.dart';
import 'package:document_app/core/ocr/margin_pass.dart';
import 'package:document_app/core/ocr/ocr_layout.dart';
import 'package:flutter_test/flutter_test.dart';

const _w = 1654;
const _h = 2339;
const _letter = 18; // the width of a letter, in pixels

/// A line of text at a place. The words are spread along it from the left (or from
/// the right for [rtl]) and keep the order in which they are given, which is the
/// order they are read in.
OcrLine line(
  String text, {
  required int left,
  required int top,
  int height = 36,
  int? size = 30,
  bool rtl = false,
  int gap = 10,
}) {
  final words = text.split(' ');
  final boxes = <OcrBox>[];
  var x = left;
  final widths = [for (final w in words) w.length * _letter];
  final total = widths.fold<int>(0, (a, b) => a + b) + gap * (words.length - 1);
  if (rtl) {
    var right = left + total;
    for (var i = 0; i < words.length; i++) {
      boxes.add(OcrBox(right - widths[i], top, right, top + height));
      right -= widths[i] + gap;
    }
  } else {
    for (var i = 0; i < words.length; i++) {
      boxes.add(OcrBox(x, top, x + widths[i], top + height));
      x += widths[i] + gap;
    }
  }
  return OcrLine(
    words: [
      for (var i = 0; i < words.length; i++) OcrWord(words[i], boxes[i], 92),
    ],
    box: OcrBox(left, top, left + total, top + height),
    size: size,
  );
}

/// The width of a text as [line] lays it out.
int _widthOf(String text, {int gap = 10}) {
  final words = text.split(' ');
  return words.fold<int>(0, (a, w) => a + w.length * _letter) +
      gap * (words.length - 1);
}

/// A line made of cells: each cell is a short text at its own place.
OcrLine cellsLine(
  List<(String, int)> cells, {
  required int top,
  bool rtl = false,
}) {
  final words = <OcrWord>[];
  for (final (text, left) in cells) {
    final width = text.length * _letter;
    words.add(OcrWord(text, OcrBox(left, top, left + width, top + 36), 90));
  }
  final box = words.map((w) => w.box).reduce((a, b) => a.union(b));
  return OcrLine(words: words, box: box, size: 30);
}

OcrLayout page(List<List<OcrLine>> paragraphs, {bool? rtl}) => OcrLayout(
  width: _w,
  height: _h,
  blocks: [
    for (final p in paragraphs)
      OcrBlockLayout(
        box: p.map((l) => l.box).reduce((a, b) => a.union(b)),
        paragraphs: [
          OcrParagraphLayout(
            lines: p,
            box: p.map((l) => l.box).reduce((a, b) => a.union(b)),
            rtl: rtl,
          ),
        ],
      ),
  ],
);

List<OcrElementKind> kinds(StructuredPage p) => [
  for (final e in p.elements) e.kind,
];

void main() {
  const analyzer = LayoutAnalyzer();

  group('reading hOCR', () {
    const sample = '''
<div class='ocr_page' id='page_1' title='image "a.png"; bbox 0 0 1654 2339; ppageno 0; scan_res 200 200'>
 <div class='ocr_carea' id='block_1_1' title="bbox 100 100 600 200">
  <p class='ocr_par' id='par_1_1' lang='ara' dir='rtl' title="bbox 100 100 600 200">
   <span class='ocr_line' id='line_1_1' title="bbox 100 100 600 140; baseline 0 -5; x_size 32; x_descenders 6; x_ascenders 8">
    <span class='ocrx_word' id='word_1_1' title='bbox 100 100 300 140; x_wconf 91'>مرحباً</span>
    <span class='ocrx_word' id='word_1_2' title='bbox 320 100 600 140; x_wconf 78'>A&amp;B &lt;x&gt;</span>
   </span>
  </p>
 </div>
 <div class='ocr_carea' id='block_1_2' title="bbox 100 300 600 400">
  <p class='ocr_par' id='par_1_2' lang='eng' title="bbox 100 300 600 400">
   <span class='ocr_line' id='line_1_2' title="bbox 100 300 600 340; x_size 30">
    <span class='ocrx_word' id='word_1_3' title='bbox 100 300 600 340; x_wconf 95'>Hello</span>
   </span>
  </p>
 </div>
</div>''';

    test('blocks, paragraphs, lines and words with their places', () {
      final layout = parseHocr(sample);
      expect(layout.width, 1654);
      expect(layout.height, 2339);
      expect(layout.blocks, hasLength(2));
      final first = layout.blocks.first.paragraphs.single;
      expect(first.rtl, isTrue);
      expect(first.lines.single.size, 32);
      expect(first.lines.single.words, hasLength(2));
      expect(first.lines.single.words.first.text, 'مرحباً');
      expect(first.lines.single.words.first.confidence, 91);
      expect(
        first.lines.single.words.first.box,
        const OcrBox(100, 100, 300, 140),
      );
      expect(layout.blocks.last.paragraphs.single.rtl, isNull);
    });

    test('the entities of a word are turned into their characters', () {
      final layout = parseHocr(sample);
      expect(
        layout.blocks.first.paragraphs.single.lines.single.words.last.text,
        'A&B <x>',
      );
    });

    test('a text that is not hOCR gives an empty page, and never throws', () {
      expect(parseHocr('').isEmpty, isTrue);
      expect(parseHocr('plain text, no tags').isEmpty, isTrue);
      expect(
        parseHocr('<div class="ocr_page" title="bbox 0 0 10 10"><span').isEmpty,
        isTrue,
      );
    });

    test('what is stored is read back as it was', () {
      final layout = parseHocr(sample);
      final back = OcrLayout.fromJsonString(layout.toJsonString())!;
      expect(back.width, layout.width);
      expect(back.blocks.length, 2);
      final a = layout.blocks.first.paragraphs.single.lines.single;
      final b = back.blocks.first.paragraphs.single.lines.single;
      expect(b.text, a.text);
      expect(b.size, a.size);
      expect(b.words.first.box, a.words.first.box);
      expect(back.blocks.first.paragraphs.single.rtl, isTrue);
      expect(OcrLayout.fromJsonString('not json'), isNull);
      expect(OcrLayout.fromJsonString(null), isNull);
    });
  });

  group('headings, paragraphs and lists', () {
    test('a larger line is a heading, and the larger the heading the lower its level', () {
      final p = analyzer.analyze(
        page([
          [line('Annual Report', left: 300, top: 200, height: 70, size: 56)],
          [line('First part', left: 140, top: 340, height: 50, size: 40)],
          [
            line('Body text goes here in a line', left: 140, top: 440),
            line('and carries on in a second one', left: 140, top: 482),
          ],
        ]),
      );
      expect(kinds(p), [
        OcrElementKind.heading,
        OcrElementKind.heading,
        OcrElementKind.paragraph,
      ]);
      expect(p.elements[0].level, 1);
      expect(p.elements[1].level, 2);
      expect(
        p.elements[2].text,
        'Body text goes here in a line and carries on in a second one',
      );
    });

    test('a gap makes a new paragraph, a normal line step does not', () {
      final p = analyze2Paragraphs();
      expect(p.elements.map((e) => e.kind), [
        OcrElementKind.paragraph,
        OcrElementKind.paragraph,
      ]);
    });

    test('bullets and numbers make a list with the markers kept and the items clean', () {
      final p = analyzer.analyze(
        page([
          [
            line('• apples and pears', left: 140, top: 300),
            line('• plums', left: 140, top: 342),
            line('• a fruit with a long name that', left: 140, top: 384),
            line('wraps onto a second line', left: 170, top: 426),
          ],
          [
            line('1. first step', left: 140, top: 700),
            line('2. second step', left: 140, top: 742),
          ],
        ]),
      );
      expect(kinds(p), [OcrElementKind.list, OcrElementKind.list]);
      expect(p.elements[0].ordered, isFalse);
      expect(p.elements[0].items, [
        'apples and pears',
        'plums',
        'a fruit with a long name that wraps onto a second line',
      ]);
      expect(p.elements[0].markers, ['•', '•', '•']);
      expect(p.elements[1].ordered, isTrue);
      expect(p.elements[1].items, ['first step', 'second step']);
      expect(p.elements[1].markers, ['1.', '2.']);
    });

    test('a line that starts with a number but is a numbered heading stays a heading', () {
      final p = analyzer.analyze(
        page([
          [line('1. Performance', left: 140, top: 300, height: 50, size: 42)],
          [
            line(
              'Deliveries grew during the year by fourteen percent',
              left: 140,
              top: 400,
            ),
          ],
          [
            line(
              'and the rest of the year went on as planned',
              left: 140,
              top: 442,
            ),
          ],
        ]),
      );
      expect(p.elements.first.kind, OcrElementKind.heading);
      expect(p.elements.first.text, '1. Performance');
    });

    test('Arabic and Latin digits and dashes are list markers too', () {
      final p = analyzer.analyze(
        page([
          [
            line('1- أولاً', left: 900, top: 300, rtl: true),
            line('٢- ثانياً', left: 900, top: 342, rtl: true),
          ],
        ]),
      );
      expect(p.elements.single.kind, OcrElementKind.list);
      expect(p.elements.single.ordered, isTrue);
      expect(p.elements.single.items, ['أولاً', 'ثانياً']);
    });
  });

  group('the edge of the page', () {
    test('a small line at the top and at the bottom are the header and the footer, a number is the page number', () {
      final p = analyzer.analyze(
        page([
          [
            line(
              'Northwind Logistics – Annual Review',
              left: 140,
              top: 60,
              height: 28,
              size: 24,
            ),
          ],
          [line('Body text of the page in one line', left: 140, top: 400)],
          [line('Confidential', left: 700, top: 2290, height: 28, size: 24)],
          [line('7', left: 820, top: 2170)],
        ]),
      );
      expect(kinds(p), [
        OcrElementKind.header,
        OcrElementKind.paragraph,
        OcrElementKind.footer,
        OcrElementKind.pageNumber,
      ]);
      expect(p.elements.last.text, '7');
    });

    test('they are left out of the plain text unless asked for, and nothing else is', () {
      final p = analyzer.analyze(
        page([
          [
            line(
              'Running head of the book',
              left: 140,
              top: 60,
              height: 28,
              size: 24,
            ),
          ],
          [line('Body text of the page in one line', left: 140, top: 400)],
          [line('12', left: 820, top: 2170)],
        ]),
      );
      expect(p.toPlainText(), 'Body text of the page in one line');
      expect(
        p.toPlainText(furniture: true),
        'Running head of the book\n\nBody text of the page in one line\n\n12',
      );
    });

    test('a big title at the top is a heading, not a header', () {
      final p = analyzer.analyze(
        page([
          [line('Harbour Gazette', left: 400, top: 110, height: 80, size: 60)],
          [
            line(
              'A paragraph under the title of the page',
              left: 140,
              top: 330,
            ),
          ],
        ]),
      );
      expect(p.elements.first.kind, OcrElementKind.heading);
    });

    test('the last lines of a full page are body, not a footer', () {
      final lines = [
        for (var i = 0; i < 40; i++)
          line(
            'Line number $i of a very full page of text',
            left: 140,
            top: 200 + i * 52,
          ),
      ];
      final p = analyzer.analyze(page([lines]));
      expect(p.elements.where((e) => e.kind == OcrElementKind.footer), isEmpty);
      expect(p.toPlainText(), contains('Line number 39'));
    });
  });

  group('paragraphs marked by an indent, as books set them', () {
    // Lines of one step, 52 px apart, on the same block of the engine: only the
    // indent of the first line says where a paragraph starts (r_en_indian228,
    // r_ar_qutb71: three paragraphs were shown as one).
    List<OcrLine> lines(List<(String, int)> rows, {bool rtl = false}) => [
      for (var i = 0; i < rows.length; i++)
        line(
          rows[i].$1,
          left: rtl
              ? 1400 - rows[i].$2 - _widthOf(rows[i].$1)
              : 200 + rows[i].$2,
          top: 600 + i * 52,
          rtl: rtl,
        ),
    ];

    test('left to right', () {
      final result = analyzer.analyze(
        page([
          lines([
            ('The first line of the first paragraph stands in', 36),
            ('and the second line of it goes back to the edge', 0),
            ('until the last line ends it with a full stop.', 0),
            ('Another paragraph starts here with its own indent', 36),
            ('and it goes on for one more line than the first.', 0),
          ]),
        ]),
      );
      expect(kinds(result), [
        OcrElementKind.paragraph,
        OcrElementKind.paragraph,
      ]);
      expect(result.elements.last.text, startsWith('Another paragraph'));
    });

    test('right to left', () {
      final result = analyzer.analyze(
        page([
          lines(rtl: true, [
            ('هذا هو السطر الأول من الفقرة الأولى في الصفحة', 50),
            ('وهذا هو السطر الثاني منها يعود إلى حافة النص', 0),
            ('ثم ينتهي الكلام هنا.', 0),
            ('وهذه فقرة أخرى تبدأ بمسافة في أول السطر منها', 50),
            ('ثم تمضي إلى سطر آخر يعود إلى الحافة مرة أخرى', 0),
          ]),
        ], rtl: true),
      );
      expect(kinds(result), [
        OcrElementKind.paragraph,
        OcrElementKind.paragraph,
      ]);
      expect(result.elements.last.text, startsWith('وهذه فقرة'));
    });

    test('the second line of an entry with a hanging indent is not one', () {
      final result = analyzer.analyze(
        page([
          lines([
            ('Smith, J. The long title of a book that goes on to', 0),
            ('the next line, which stands in from the edge. 1950', 36),
            ('Taylor, B. Another long title of a book which goes', 0),
            ('on to the next line, which stands in as well. 1951', 36),
          ]),
        ]),
      );
      for (final e in result.elements) {
        expect(e.text, isNot(startsWith('the next line')));
        expect(e.text, isNot(startsWith('on to the next line')));
      }
    });

    test(
      'a slightly larger step after a short last line starts a paragraph',
      () {
        // h_ar_law48 and many typed documents: 1.3 times the step, no indent.
        final result = analyzer.analyze(
          page([
            [
              line(
                'The first line of the first paragraph is a long one',
                left: 200,
                top: 600,
              ),
              line(
                'and so is the second line of it, up to the margin',
                left: 200,
                top: 652,
              ),
              line('and then it ends', left: 200, top: 704),
              line(
                'Another paragraph starts after a little more space',
                left: 200,
                top: 770,
              ),
              line(
                'and goes on for one more line up to the margin too',
                left: 200,
                top: 822,
              ),
            ],
          ]),
        );
        expect(kinds(result), [
          OcrElementKind.paragraph,
          OcrElementKind.paragraph,
        ]);
      },
    );
  });

  group('the letters of an Arabic line seem larger than they are', () {
    // The engine measures the height of Arabic words, and that jumps from line to
    // line: 28 of the 33 false headings of the real pages were running text.
    OcrLine right(String t, int top, {int height = 36}) =>
        line(t, left: 1400 - _widthOf(t), top: top, height: height, rtl: true);

    test('the first line of a paragraph is not a heading', () {
      // h_ar_law48, h_ar_jua3, h_ar_rum5.
      final result = analyzer.analyze(
        page([
          [
            right(
              'يمكن الطعن بالتعرض والنقض في القرارات الصادرة',
              600,
              height: 48,
            ),
            right('والقواعد والآجال المنصوص عليها في قانون المسطرة', 652),
            right('غير أن الطعن المرفوع من لدن النقيب باسم الهيئة', 704),
            right('والقواعد والآجال المنصوص عليها في قانون المسطرة', 756),
            right('غير أن الطعن المرفوع من لدن النقيب باسم الهيئة', 808),
            right('والقواعد والآجال المنصوص عليها في قانون المسطرة', 860),
          ],
        ], rtl: true),
      );
      expect(kinds(result), [OcrElementKind.paragraph]);
    });

    test('the last line of a paragraph is not a heading', () {
      // h_ar_rep49, r_ar_qutb61.
      final result = analyzer.analyze(
        page([
          [
            right('يمكن الطعن بالتعرض والنقض في القرارات الصادرة', 600),
            right('والقواعد والآجال المنصوص عليها في قانون المسطرة', 652),
            right('غير أن الطعن المرفوع من لدن النقيب باسم الهيئة', 704),
            right('والقواعد والآجال المنصوص عليها في قانون المسطرة', 756),
            right('وكفاية العامل ورضاه', 808, height: 50),
          ],
        ], rtl: true),
      );
      expect(kinds(result), [OcrElementKind.paragraph]);
    });

    test('a title over its paragraph still is one', () {
      final result = analyzer.analyze(
        page([
          [right('مشكلة العمل والأجور', 520, height: 50)],
          [
            right('يمكن الطعن بالتعرض والنقض في القرارات الصادرة', 600),
            right('والقواعد والآجال المنصوص عليها في قانون المسطرة', 652),
            right('غير أن الطعن المرفوع من لدن النقيب باسم الهيئة', 704),
            right('والقواعد والآجال المنصوص عليها في قانون المسطرة', 756),
          ],
        ], rtl: true),
      );
      expect(kinds(result), [OcrElementKind.heading, OcrElementKind.paragraph]);
    });
  });

  test('a large mark without letters is not a heading', () {
    // `=`, `|(` and `+` were read from stains and rules.
    final result = analyzer.analyze(
      page([
        [line('+', left: 200, top: 300, height: 73, size: 70)],
        [
          line('The first line of the text of the page', left: 200, top: 600),
          line('and the second line of the text of it.', left: 200, top: 652),
        ],
      ]),
    );
    expect(kinds(result), everyElement(OcrElementKind.paragraph));
    expect(result.toPlainText(), contains('+'));
  });

  group('a line set in the middle over a paragraph', () {
    test('is a heading even at the size of the text', () {
      // The articles of a law: `المادة 142`, bold, no larger than the text.
      OcrLine right(String t, int top) =>
          line(t, left: 1400 - _widthOf(t), top: top, rtl: true);
      final title = 'المادة ١٤٢';
      final result = analyzer.analyze(
        page([
          [
            right('هذا سطر طويل من نص القانون يصل إلى آخر الصفحة تقريبا', 600),
            right('وهذا سطر ثان من نص القانون يصل إلى آخر الصفحة أيضا', 652),
            right('ثم ينتهي النص هنا.', 704),
            line(title, left: 985 - _widthOf(title) ~/ 2, top: 772, rtl: true),
            right('وهذا سطر طويل من المادة التالية يصل إلى آخر الصفحة', 840),
            right('وهذا سطر آخر من المادة التالية يصل إلى آخرها كذلك', 892),
          ],
        ], rtl: true),
      );
      expect(kinds(result), [
        OcrElementKind.paragraph,
        OcrElementKind.heading,
        OcrElementKind.paragraph,
      ]);
      expect(result.elements[1].text, title);
    });
  });

  group('a line printed along the side of the page', () {
    // h_en_jua4: `All Rights Reserved - Library of ...` runs up the margin. Its
    // words were put in the order of their left edges, which is no order at all,
    // and its size made it the first heading.
    OcrLine upright(String text) {
      final words = text.split(' ');
      var bottom = 1800;
      final out = <OcrWord>[];
      for (var i = 0; i < words.length; i++) {
        final length = words[i].length * _letter;
        // The words lie on one another; a tail makes some of them start earlier.
        final left = words[i].contains('g') ? 1500 : 1504;
        out.add(
          OcrWord(words[i], OcrBox(left, bottom - length, 1540, bottom), 90),
        );
        bottom -= length + 10;
      }
      return OcrLine(
        words: out,
        box: out.map((w) => w.box).reduce((a, b) => a.union(b)),
        size: 36,
      );
    }

    test('a mark many lines tall does not pull the lines beside it together', () {
      // r_en_uksign14 as a photo: the dark edge of the picture was read as `ee`,
      // 16 wide and 537 tall, and the lines beside it came out last line first.
      const texts = [
        'The first line of the text beside the edge of',
        'the photo and the second line of the text of',
        'the page that ends in a full stop.',
      ];
      const mark = OcrLine(
        words: [OcrWord('ee', OcrBox(0, 390, 16, 960), 40)],
        box: OcrBox(0, 390, 16, 960),
        size: 500,
      );
      final result = analyzer.analyze(
        page([
          [mark],
          [
            // Each line starts a little before the one over it, as on a turned page.
            for (var i = 0; i < texts.length; i++)
              line(texts[i], left: 190 - i * 2, top: 400 + i * 52),
          ],
          [
            for (var i = 0; i < 4; i++)
              cellsLine([
                ('${20 + i * 10}', 320),
                ('${15 * (i + 1)}', 620),
              ], top: 640 + i * 52),
          ],
        ]),
      );
      final text = result.elements.map((e) => e.text).join(' ');
      expect(text, startsWith(texts.join(' ')));
      expect(result.elements.last.text, 'ee');
      expect(kinds(result), contains(OcrElementKind.table));
    });

    test('keeps the order of the engine and comes after the page', () {
      const stamp = 'All Rights Reserved Library of the University';
      final result = analyzer.analyze(
        page([
          [upright(stamp)],
          [
            line('The first line of the text of the page', left: 200, top: 400),
            line('and the second line of the text of it.', left: 200, top: 452),
          ],
        ]),
      );
      expect(result.elements.last.text, stamp);
      expect(result.elements.last.kind, isNot(OcrElementKind.heading));
      expect(result.elements.first.text, startsWith('The first line'));
    });
  });

  group('columns and reading order', () {
    test('two columns of a left-to-right page are read left then right', () {
      final p = analyzer.analyze(
        page([
          [line('Left column first paragraph here', left: 140, top: 400)],
          [line('Right column first paragraph here', left: 900, top: 400)],
          [line('Left column second paragraph here', left: 140, top: 700)],
          [line('Right column second paragraph here', left: 900, top: 700)],
        ]),
      );
      expect(p.elements.map((e) => e.text), [
        'Left column first paragraph here',
        'Left column second paragraph here',
        'Right column first paragraph here',
        'Right column second paragraph here',
      ]);
    });

    test('two columns of a right-to-left page are read right then left', () {
      final p = analyzer.analyze(
        page([
          [line('العمود الأيمن الفقرة الأولى', left: 900, top: 400, rtl: true)],
          [line('العمود الأيسر الفقرة الأولى', left: 140, top: 400, rtl: true)],
          [
            line(
              'العمود الأيمن الفقرة الثانية',
              left: 900,
              top: 700,
              rtl: true,
            ),
          ],
          [
            line(
              'العمود الأيسر الفقرة الثانية',
              left: 140,
              top: 700,
              rtl: true,
            ),
          ],
        ]),
      );
      expect(p.rtl, isTrue);
      expect(p.elements.map((e) => e.text), [
        'العمود الأيمن الفقرة الأولى',
        'العمود الأيمن الفقرة الثانية',
        'العمود الأيسر الفقرة الأولى',
        'العمود الأيسر الفقرة الثانية',
      ]);
    });

    test('a title across the page comes before the columns under it', () {
      final p = analyzer.analyze(
        page([
          [line('Right column text of the news', left: 900, top: 500)],
          [line('Left column text of the news', left: 140, top: 500)],
          [line('City News', left: 600, top: 200, height: 80, size: 60)],
        ]),
      );
      expect(p.elements.first.text, 'City News');
      expect(p.elements[1].text, 'Left column text of the news');
    });
  });

  group('tables', () {
    List<OcrLine> rows(bool rtl) => [
      cellsLine(
        [('Month', 140), ('Item', 500), ('Amount', 860), ('Status', 1200)],
        top: 600,
        rtl: rtl,
      ),
      cellsLine(
        [('January', 140), ('Repairs', 500), ('12,500', 860), ('Paid', 1200)],
        top: 660,
        rtl: rtl,
      ),
      cellsLine(
        [('February', 140), ('Power', 500), ('8,200', 860), ('Paid', 1200)],
        top: 720,
        rtl: rtl,
      ),
    ];

    test('rows of short cells under one another are a table, cell by cell', () {
      final p = analyzer.analyze(
        page([
          [
            line(
              'The table below lists the costs of the year',
              left: 140,
              top: 400,
            ),
          ],
          [...rows(false)],
        ]),
      );
      expect(kinds(p), [OcrElementKind.paragraph, OcrElementKind.table]);
      expect(p.elements.last.rows, [
        ['Month', 'Item', 'Amount', 'Status'],
        ['January', 'Repairs', '12,500', 'Paid'],
        ['February', 'Power', '8,200', 'Paid'],
      ]);
    });

    test('in a right-to-left page the first cell is the right one', () {
      final p = analyzer.analyze(
        page([
          [
            cellsLine([
              ('الشهر', 1300),
              ('البند', 900),
              ('المبلغ', 500),
            ], top: 600),
            cellsLine([
              ('يناير', 1300),
              ('الصيانة', 900),
              ('12,500', 500),
            ], top: 660),
            cellsLine([
              ('فبراير', 1300),
              ('الكهرباء', 900),
              ('8,200', 500),
            ], top: 720),
          ],
        ]),
      );
      expect(p.elements.single.kind, OcrElementKind.table);
      expect(p.elements.single.rows.first, ['الشهر', 'البند', 'المبلغ']);
      expect(p.elements.single.rows[1], ['يناير', 'الصيانة', '12,500']);
    });

    test('cells that the engine put on lines of their own still make rows', () {
      OcrLine cell(String t, int left, int top) =>
          line(t, left: left, top: top);
      final p = analyzer.analyze(
        page([
          [cell('Item', 140, 600)],
          [cell('Code', 700, 600)],
          [cell('Price', 1200, 600)],
          [cell('Lamp', 140, 660)],
          [cell('DL-100', 700, 660)],
          [cell('24.90', 1200, 660)],
          [cell('Chair', 140, 720)],
          [cell('OC-220', 700, 720)],
          [cell('139.00', 1200, 720)],
        ]),
      );
      expect(p.elements.single.kind, OcrElementKind.table);
      expect(p.elements.single.rows, [
        ['Item', 'Code', 'Price'],
        ['Lamp', 'DL-100', '24.90'],
        ['Chair', 'OC-220', '139.00'],
      ]);
    });

    test('prose in two columns is not a table', () {
      final p = analyzer.analyze(
        page([
          [
            cellsLine([
              ('The city council confirmed a new ferry route', 140),
              ('The central library will stay open until midnight', 900),
            ], top: 600),
            cellsLine([
              ('linking the old harbour with the northern', 140),
              ('on weekdays during the exam season and students', 900),
            ], top: 650),
            cellsLine([
              ('district and services will start in May with', 140),
              ('can book study rooms through the website', 900),
            ], top: 700),
          ],
        ]),
      );
      expect(p.elements.any((e) => e.kind == OcrElementKind.table), isFalse);
    });

    test('a cell that stands higher than its row is not lost', () {
      // The engine gives the row as one line; the raised cell is no part of the row
      // the others make, and it was in no element at all.
      OcrLine raised() {
        final row = cellsLine([
          ('North', 200),
          ('640', 600),
          ('97', 1000),
        ], top: 600);
        const up = OcrWord('higher', OcrBox(1340, 540, 1460, 560), 80);
        return OcrLine(
          words: [...row.words, up],
          box: row.box.union(up.box),
          size: 30,
        );
      }

      final result = analyzer.analyze(
        page([
          [
            raised(),
            for (final (i, name) in const ['South', 'East', 'West'].indexed)
              cellsLine([
                (name, 200),
                ('${810 - i}', 600),
                ('${95 + i}', 1000),
              ], top: 660 + i * 60),
          ],
        ]),
      );
      final table = result.elements.singleWhere(
        (e) => e.kind == OcrElementKind.table,
      );
      expect(table.rows.first, ['North', '640', '97']);
      expect(table.rows, hasLength(4));
      expect('higher'.allMatches(result.toPlainText()), hasLength(1));
    });

    test('the words of a table are not lost and not repeated', () {
      final p = analyzer.analyze(page([rows(false)]));
      final flat = p.toPlainText().replaceAll('\t', ' ').split(RegExp(r'\s+'));
      expect(flat.where((w) => w == 'Paid'), hasLength(2));
      expect(flat, contains('12,500'));
    });
  });

  group('what the analysis must never do', () {
    test('it keeps every word of a page, in some element', () {
      final layout = page([
        [line('A heading line', left: 300, top: 200, height: 60, size: 48)],
        [
          line('Paragraph text one two three', left: 140, top: 400),
          line('four five six seven eight', left: 140, top: 442),
        ],
        [
          line('• item alpha', left: 140, top: 700),
          line('• item beta', left: 140, top: 742),
        ],
      ]);
      final input = layout.lines
          .expand((l) => l.words.map((w) => w.text))
          .toSet();
      final p = analyzer.analyze(layout);
      final output = p.toPlainText(furniture: true);
      for (final word in input) {
        if (word == '•') continue;
        expect(output, contains(word));
      }
    });

    test('an empty page gives an empty result', () {
      final p = analyzer.analyze(
        const OcrLayout(width: 100, height: 100, blocks: []),
      );
      expect(p.isEmpty, isTrue);
      expect(p.toPlainText(), '');
    });

    test('a page of one line is one paragraph', () {
      final p = analyzer.analyze(
        page([
          [line('Just one line of text', left: 140, top: 500)],
        ]),
      );
      expect(p.elements.single.kind, OcrElementKind.paragraph);
    });
  });

  group('columns of text with a table inside one of them', () {
    // A left column of running text, and a right column that has text and a small
    // table whose rows stand on the same height as lines of the left column. This is
    // how a two-column manual or a report looks; the table must stay in its column.
    OcrLayout twoColumns({bool withTitle = false}) {
      final left = <List<OcrLine>>[
        for (var i = 0; i < 12; i++)
          [
            line(
              'left column text line ${i + 1} here',
              left: 140,
              top: 400 + i * 42,
            ),
          ],
      ];
      final right = <List<OcrLine>>[
        [line('Table 3-2 Size of STOP sign', left: 900, top: 400)],
        [
          cellsLine([('Speed (mph)', 900), ('Size (mm)', 1250)], top: 442),
        ],
        [
          cellsLine([('Up to 30', 900), ('750', 1250)], top: 484),
        ],
        [
          cellsLine([('31 to 40', 900), ('900', 1250)], top: 526),
        ],
        [
          cellsLine([('41 to 50', 900), ('1200', 1250)], top: 568),
        ],
        for (var i = 0; i < 6; i++)
          [
            line(
              'right column text line ${i + 1} here',
              left: 900,
              top: 700 + i * 42,
            ),
          ],
      ];
      return page([
        if (withTitle)
          [
            line(
              'A Title That Runs Across Both Columns Of The Page',
              left: 140,
              top: 300,
              size: 52,
              height: 60,
            ),
          ],
        ...left,
        ...right,
      ]);
    }

    test('the table stays in the right column and the lines are not mixed', () {
      final p = analyzer.analyze(twoColumns());
      final leftText = p.elements
          .where(
            (e) =>
                e.kind == OcrElementKind.paragraph &&
                e.text.contains('left column'),
          )
          .map((e) => e.text)
          .join(' ');
      // All twelve lines of the left column are in paragraphs of their own...
      for (var i = 1; i <= 12; i++) {
        expect(leftText, contains('left column text line $i here'));
      }
      // ...with nothing of the right column inside them.
      expect(leftText, isNot(contains('right column')));
      expect(leftText, isNot(contains('Speed')));
      // The table has only its own cells.
      final table = p.elements.singleWhere(
        (e) => e.kind == OcrElementKind.table,
      );
      expect(table.rows.first, ['Speed (mph)', 'Size (mm)']);
      expect(table.rows.length, 4);
      expect(table.rows.expand((r) => r).join(' '), isNot(contains('left')));
    });

    test('the left column is read before the right one', () {
      final p = analyzer.analyze(twoColumns());
      final all = p.toPlainText();
      final lastLeft = all.indexOf('left column text line 12 here');
      expect(lastLeft, greaterThanOrEqualTo(0));
      expect(lastLeft, lessThan(all.indexOf('Table 3-2')));
    });

    test('a title across both columns comes first', () {
      final p = analyzer.analyze(twoColumns(withTitle: true));
      expect(p.elements.first.kind, OcrElementKind.heading);
      expect(p.elements.first.text, startsWith('A Title That Runs'));
      expect(
        p.toPlainText().indexOf('left column text line 1 '),
        greaterThan(0),
      );
    });

    test('a table across the page is not taken for two columns', () {
      final rows = [
        for (var i = 0; i < 8; i++)
          [
            cellsLine([
              ('Item ${i + 1}', 140),
              ('${(i + 1) * 10}', 700),
              ('${(i + 1) * 3}.5', 1300),
            ], top: 400 + i * 44),
          ],
      ];
      final p = analyzer.analyze(page(rows));
      expect(
        p.elements.where((e) => e.kind == OcrElementKind.table),
        hasLength(1),
      );
    });
  });

  group('nothing is lost or repeated', () {
    test('every letter of a page with columns, a table and a list is in the organised text', () {
      final layout = page([
        [
          line(
            'Heading Of The Page',
            left: 140,
            top: 150,
            size: 52,
            height: 60,
          ),
        ],
        for (var i = 0; i < 8; i++)
          [
            line(
              'left prose line ${i + 1} stands',
              left: 140,
              top: 400 + i * 42,
            ),
          ],
        for (var i = 0; i < 8; i++)
          [
            line(
              'right prose line ${i + 1} stands',
              left: 900,
              top: 400 + i * 42,
            ),
          ],
        [line('- first item of a list', left: 140, top: 900)],
        [line('- second item of a list', left: 140, top: 950)],
        [
          cellsLine([('Name', 140), ('Count', 700)], top: 1100),
        ],
        [
          cellsLine([('Alpha', 140), ('12', 700)], top: 1144),
        ],
        [
          cellsLine([('Beta', 140), ('34', 700)], top: 1188),
        ],
      ]);
      String letters(String t) =>
          (t.runes.where((r) => r > 0x20).toList()..sort())
              .map(String.fromCharCode)
              .join();
      String hyphenless(String t) => letters(t).replaceAll('-', '');
      final p = analyzer.analyze(layout);
      expect(
        hyphenless(p.toPlainText(furniture: true)),
        hyphenless(layout.lines.map((l) => l.text).join(' ')),
      );
    });
  });

  group('lines that mix Arabic and Latin', () {
    // A word at a place; the lines below are written the way the page shows them
    // (left to right), as the engine reports them.
    OcrWord w(String text, int left, int right, {int top = 600}) =>
        OcrWord(text, OcrBox(left, top, right, top + 36), 90);

    OcrLine visual(List<OcrWord> words, {int top = 600}) => OcrLine(
      words: words,
      box: words.map((e) => e.box).reduce((a, b) => a.union(b)),
      size: 30,
    );

    List<String> logical(List<OcrWord> words, bool rtl) =>
        logicalWords(words, rtl).map((e) => e.text).toList();

    test('an English name inside Arabic keeps its own order', () {
      // The page shows: DHL Express شركة عبر  (left to right) for an Arabic line.
      final words = [
        w('DHL', 100, 170),
        w('Express', 180, 300),
        w('شركة', 310, 380),
        w('عبر', 390, 440),
      ];
      expect(logical(words, true), ['عبر', 'شركة', 'DHL', 'Express']);
    });

    test('the groups of a phone number are not turned round', () {
      // Logical: الهاتف: 0212 555 01 00 ; on the page the groups run right to left.
      final words = [
        w('00', 100, 140),
        w('01', 150, 190),
        w('555', 200, 260),
        w('0212', 270, 350),
        w('الهاتف:', 360, 460),
      ];
      expect(logical(words, true), ['الهاتف:', '0212', '555', '01', '00']);
    });

    test('a left-to-right line is read left to right', () {
      final words = [
        w('Hello', 100, 200),
        w('عالم', 210, 280),
        w('world', 290, 380),
      ];
      expect(logical(words, false), ['Hello', 'عالم', 'world']);
    });

    test(
      'a web address at the end of an Arabic line stays whole and in place',
      () {
        final p = const LayoutAnalyzer().analyze(
          page([
            [
              visual([
                w('info@alamal-school.example', 100, 560),
                w('الإلكتروني:', 570, 700),
                w('البريد', 710, 800),
              ]),
            ],
          ]),
          rtl: true,
        );
        expect(
          p.elements.single.text,
          'البريد الإلكتروني: info@alamal-school.example',
        );
      },
    );
  });

  group('what the engine reads badly', () {
    test('a number with a decimal point is not a numbered item', () {
      final p = const LayoutAnalyzer().analyze(
        page([
          [
            line('Deliveries improved from', left: 140, top: 400),
            line('91.5% to 96.2% after the new system', left: 140, top: 442),
          ],
        ]),
      );
      expect(p.elements.single.kind, OcrElementKind.paragraph);
      expect(p.elements.single.text, contains('91.5%'));
    });

    test('a bullet read as a sign still makes the items a list', () {
      final p = const LayoutAnalyzer().analyze(
        page([
          [line('» First thing to do today', left: 140, top: 400)],
          [line('* Second thing to do today', left: 140, top: 452)],
        ]),
      );
      final list = p.elements.single;
      expect(list.kind, OcrElementKind.list);
      expect(list.items, [
        'First thing to do today',
        'Second thing to do today',
      ]);
    });

    test('a short line of its own a little larger than the text is a sub-heading', () {
      final p = const LayoutAnalyzer().analyze(
        page([
          [line('1. Performance', left: 140, top: 300, size: 34)],
          [
            line(
              'Deliveries grew during the whole year and the volume rose again',
              left: 140,
              top: 400,
            ),
            line(
              'after the new routing system went live in the summer months',
              left: 140,
              top: 442,
            ),
            line(
              'and the complaints fell to a record low in the autumn quarter',
              left: 140,
              top: 484,
            ),
          ],
          [
            line(
              'Second paragraph of the same size as the first one is here',
              left: 140,
              top: 600,
            ),
            line(
              'and it also runs over a second line of the same page body',
              left: 140,
              top: 642,
            ),
          ],
        ]),
      );
      expect(p.elements.first.kind, OcrElementKind.heading);
      expect(p.elements.first.text, '1. Performance');
      expect(
        p.elements.skip(1).every((e) => e.kind == OcrElementKind.paragraph),
        isTrue,
      );
    });

    test(
      'a body line the engine sizes too big is not a heading in an Arabic page',
      () {
        // The size the engine gives for Arabic jumps (22 to 46 on lines of one
        // size); the height of the box is what counts.
        final lines = [
          for (var i = 0; i < 4; i++)
            line(
              'كان الطقس جميلا في المدينة اليوم والناس في الشوارع',
              left: 140,
              top: 400 + i * 42,
              rtl: true,
              size: i == 2 ? 48 : 28,
            ),
        ];
        final p = const LayoutAnalyzer().analyze(page([lines]), rtl: true);
        expect(p.elements.single.kind, OcrElementKind.paragraph);
      },
    );
  });

  group('the second look at the foot of the page', () {
    OcrLayout mainPage() => page([
      [line('The last line of the body text', left: 140, top: 2000)],
      [line('Company footer text', left: 140, top: 2200, size: 22, height: 28)],
    ]);

    OcrLayout strip(List<OcrLine> lines) => OcrLayout(
      width: _w,
      height: _h - MarginPass.stripTop(_h),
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

    test('the strip starts at the last 12 percent of the page', () {
      expect(MarginPass.stripTop(2339), 2058);
      expect(MarginPass.stripTop(1000), 880);
    });

    test(
      'a page number the first pass missed is added, in the page coordinates',
      () {
        final top = MarginPass.stripTop(_h);
        final number = OcrLine(
          words: [OcrWord('8', OcrBox(820, 190, 836, 214), 90)],
          box: const OcrBox(820, 190, 836, 214),
          size: 24,
        );
        final merged = MarginPass.merge(mainPage(), strip([number]), top);
        final added = merged.lines.last;
        expect(added.text, '8');
        expect(added.box.top, 190 + top);
        final structured = const LayoutAnalyzer().analyze(merged);
        expect(structured.elements.last.kind, OcrElementKind.pageNumber);
      },
    );

    test('a line the first pass already has is not added twice', () {
      final top = MarginPass.stripTop(_h);
      // The footer, as the strip reads it: same row, same place.
      final footer = line(
        'Company footer text',
        left: 140,
        top: 2200 - top,
        size: 22,
        height: 28,
      );
      final merged = MarginPass.merge(mainPage(), strip([footer]), top);
      expect(merged.lines.length, mainPage().lines.length);
    });

    test('a line cut by the edge of the strip is not added', () {
      final top = MarginPass.stripTop(_h);
      final half = line('half of a line', left: 140, top: 0, height: 10);
      final merged = MarginPass.merge(mainPage(), strip([half]), top);
      expect(merged.lines.length, mainPage().lines.length);
    });

    test('nothing read in the strip changes the page', () {
      final main = mainPage();
      expect(
        identical(
          MarginPass.merge(
            main,
            const OcrLayout(width: 1, height: 1, blocks: []),
            2058,
          ),
          main,
        ),
        isTrue,
      );
    });
  });
}

StructuredPage analyze2Paragraphs() => const LayoutAnalyzer().analyze(
  page([
    [
      line('First paragraph has two lines of words', left: 140, top: 400),
      line('and this is its second line', left: 140, top: 442),
    ],
    [
      line('Second paragraph starts after a gap', left: 140, top: 560),
      line('and also has two lines of its own', left: 140, top: 602),
    ],
  ]),
);
