import 'dart:convert';
import 'dart:math' as math;

/// A rectangle in the pixels of the page that was read, with the origin at the
/// top left (`right` and `bottom` are exclusive).
class OcrBox {
  const OcrBox(this.left, this.top, this.right, this.bottom);

  final int left;
  final int top;
  final int right;
  final int bottom;

  int get width => right - left;
  int get height => bottom - top;
  double get centerX => (left + right) / 2;
  double get centerY => (top + bottom) / 2;

  /// The smallest box that holds both.
  OcrBox union(OcrBox other) => OcrBox(
    math.min(left, other.left),
    math.min(top, other.top),
    math.max(right, other.right),
    math.max(bottom, other.bottom),
  );

  /// How much of the horizontal extent of the narrower box lies inside the
  /// other one, from 0 to 1.
  double horizontalOverlap(OcrBox other) {
    final shared = math.min(right, other.right) - math.max(left, other.left);
    if (shared <= 0) return 0;
    return shared / math.max(1, math.min(width, other.width));
  }

  /// The same for the vertical extent.
  double verticalOverlap(OcrBox other) {
    final shared = math.min(bottom, other.bottom) - math.max(top, other.top);
    if (shared <= 0) return 0;
    return shared / math.max(1, math.min(height, other.height));
  }

  List<int> toJson() => [left, top, right, bottom];

  static OcrBox fromJson(List<Object?> json) => OcrBox(
    (json[0]! as num).toInt(),
    (json[1]! as num).toInt(),
    (json[2]! as num).toInt(),
    (json[3]! as num).toInt(),
  );

  @override
  bool operator ==(Object other) =>
      other is OcrBox &&
      other.left == left &&
      other.top == top &&
      other.right == right &&
      other.bottom == bottom;

  @override
  int get hashCode => Object.hash(left, top, right, bottom);

  @override
  String toString() => 'OcrBox($left, $top, $right, $bottom)';
}

/// One word as the engine read it, in the logical order of reading, with where it
/// stands on the page and how sure the engine is of it (0 to 100).
class OcrWord {
  const OcrWord(this.text, this.box, this.confidence);

  final String text;
  final OcrBox box;
  final double confidence;
}

/// A line of words.
class OcrLine {
  const OcrLine({required this.words, required this.box, this.size});

  final List<OcrWord> words;
  final OcrBox box;

  /// The size of the letters of the line in pixels, as the engine estimates it
  /// (the same for Arabic, Turkish and English, unlike the height of the box),
  /// or null when the engine did not say.
  final int? size;

  String get text => words.map((w) => w.text).join(' ');
}

/// A paragraph as the engine sees it: lines that belong together, with the
/// direction the engine found for them (`rtl`, `ltr` or null).
class OcrParagraphLayout {
  const OcrParagraphLayout({required this.lines, required this.box, this.rtl});

  final List<OcrLine> lines;
  final OcrBox box;
  final bool? rtl;
}

/// A block (a column, a cell, a picture caption) as the engine cuts the page.
class OcrBlockLayout {
  const OcrBlockLayout({required this.paragraphs, required this.box});

  final List<OcrParagraphLayout> paragraphs;
  final OcrBox box;
}

/// Everything the engine knows about the place of the words on one page. It is
/// what the structure of the page (headings, lists, tables, columns) is worked
/// out from, and it is kept with the text so that this can be done again, better,
/// without reading the page again.
class OcrLayout {
  const OcrLayout({
    required this.width,
    required this.height,
    required this.blocks,
  });

  final int width;
  final int height;
  final List<OcrBlockLayout> blocks;

  bool get isEmpty => blocks.every((b) => b.paragraphs.isEmpty);

  /// Every line of the page, in the order the engine gave them.
  Iterable<OcrLine> get lines sync* {
    for (final block in blocks) {
      for (final paragraph in block.paragraphs) {
        yield* paragraph.lines;
      }
    }
  }

  /// The compact form that is stored: no names, only numbers and words.
  String toJsonString() => jsonEncode({
    'w': width,
    'h': height,
    'b': [
      for (final b in blocks)
        {
          'x': b.box.toJson(),
          'p': [
            for (final p in b.paragraphs)
              {
                'x': p.box.toJson(),
                if (p.rtl != null) 'r': p.rtl! ? 1 : 0,
                'l': [
                  for (final l in p.lines)
                    {
                      'x': l.box.toJson(),
                      if (l.size != null) 's': l.size,
                      'w': [
                        for (final w in l.words)
                          [w.text, ...w.box.toJson(), w.confidence.round()],
                      ],
                    },
                ],
              },
          ],
        },
    ],
  });

  /// Reads what [toJsonString] wrote; null if it is not that.
  static OcrLayout? fromJsonString(String? text) {
    if (text == null || text.isEmpty) return null;
    try {
      final map = jsonDecode(text) as Map<String, Object?>;
      return OcrLayout(
        width: (map['w']! as num).toInt(),
        height: (map['h']! as num).toInt(),
        blocks: [for (final b in map['b']! as List<Object?>) _block(b! as Map)],
      );
    } catch (_) {
      return null;
    }
  }

  static OcrBlockLayout _block(Map<Object?, Object?> b) => OcrBlockLayout(
    box: OcrBox.fromJson(b['x']! as List<Object?>),
    paragraphs: [
      for (final p in b['p']! as List<Object?>) _paragraph(p! as Map),
    ],
  );

  static OcrParagraphLayout _paragraph(Map<Object?, Object?> p) =>
      OcrParagraphLayout(
        box: OcrBox.fromJson(p['x']! as List<Object?>),
        rtl: p['r'] == null ? null : p['r'] == 1,
        lines: [for (final l in p['l']! as List<Object?>) _line(l! as Map)],
      );

  static OcrLine _line(Map<Object?, Object?> l) => OcrLine(
    box: OcrBox.fromJson(l['x']! as List<Object?>),
    size: (l['s'] as num?)?.toInt(),
    words: [for (final w in l['w']! as List<Object?>) _word(w! as List)],
  );

  static OcrWord _word(List<Object?> w) => OcrWord(
    w[0]! as String,
    OcrBox.fromJson(w.sublist(1, 5)),
    (w[5]! as num).toDouble(),
  );
}
