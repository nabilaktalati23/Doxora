import 'dart:math' as math;

import 'package:document_app/core/ocr/ocr_layout.dart';
import 'package:document_app/core/ocr/script.dart';

/// What a piece of a page is.
enum OcrElementKind {
  /// A title or a sub-title ([OcrElement.level] 1 is the largest).
  heading,

  /// A paragraph of running text.
  paragraph,

  /// A list: bullets or numbers ([OcrElement.items]).
  list,

  /// A table ([OcrElement.rows]).
  table,

  /// The line at the top of the page that repeats from page to page.
  header,

  /// The line at the bottom of the page.
  footer,

  /// The number of the page.
  pageNumber,
}

/// One piece of a page: a heading, a paragraph, a list, a table, or what the page
/// carries round its edge.
class OcrElement {
  const OcrElement({
    required this.kind,
    required this.box,
    this.text = '',
    this.level = 0,
    this.rtl = false,
    this.items = const [],
    this.markers = const [],
    this.ordered = false,
    this.rows = const [],
  });

  final OcrElementKind kind;

  /// Where it stands on the page.
  final OcrBox box;

  /// The words of a heading, a paragraph, a header, a footer or a page number.
  final String text;

  /// 1 to 3 for a heading, the largest first.
  final int level;

  /// Whether it reads right to left.
  final bool rtl;

  /// The items of a list, without their markers, and the markers as they were
  /// read (`•`, `1.`, `-`...), one for each.
  final List<String> items;
  final List<String> markers;
  final bool ordered;

  /// The cells of a table, row by row, each row in reading order (so the first
  /// cell is the right one in a right-to-left table).
  final List<List<String>> rows;
}

/// A page whose words have been put in order and told apart: it is what the
/// screen shows as the organised text.
class StructuredPage {
  const StructuredPage({required this.elements, required this.rtl});

  /// In reading order: the header first, then the page, then the footer and the
  /// number of the page.
  final List<OcrElement> elements;

  /// The direction of the page as a whole.
  final bool rtl;

  bool get isEmpty => elements.isEmpty;

  /// The page as plain text. Elements are separated by an empty line; a list item
  /// is on a line of its own with its marker; the cells of a table row are
  /// separated by a tab. [furniture] adds the header, the footer and the number of
  /// the page, which are left out by default (the original text keeps them).
  String toPlainText({bool furniture = false}) {
    final parts = <String>[];
    for (final e in elements) {
      switch (e.kind) {
        case OcrElementKind.header:
        case OcrElementKind.footer:
        case OcrElementKind.pageNumber:
          if (furniture) parts.add(e.text);
        case OcrElementKind.heading:
        case OcrElementKind.paragraph:
          parts.add(e.text);
        case OcrElementKind.list:
          parts.add(
            [
              for (var i = 0; i < e.items.length; i++)
                '${e.markers[i]} ${e.items[i]}'.trim(),
            ].join('\n'),
          );
        case OcrElementKind.table:
          parts.add(e.rows.map((r) => r.join('\t')).join('\n'));
      }
    }
    return parts.where((p) => p.trim().isNotEmpty).join('\n\n');
  }
}

/// Works out the structure of a page from where its words stand: what is the
/// header and the footer, where the tables are, which way the columns read, what
/// is a heading, a list or a paragraph.
///
/// It never changes a word and never drops one: a line it does not understand is
/// kept as a paragraph. What it leaves out of [StructuredPage.toPlainText] by
/// default (the header, the footer, the number of the page) is still in the page
/// and in the original text.
class LayoutAnalyzer {
  const LayoutAnalyzer();

  StructuredPage analyze(OcrLayout layout, {bool? rtl}) {
    layout = _straightened(layout);
    final all = _readLines(layout);
    // What is printed along the side of the page (a stamp, a copyright line) is not
    // part of the text it stands beside: it comes after it.
    final upright = _uprightLines(all);
    final lines = [
      for (final l in all)
        if (!upright.contains(l)) l,
    ];
    if (lines.isEmpty) {
      return StructuredPage(elements: const [], rtl: rtl ?? false);
    }
    final pageW = math.max(1, layout.width).toDouble();
    final pageH = math.max(1, layout.height).toDouble();
    final pageRtl = rtl ?? _pageIsRtl(lines);
    // Now that the direction of the page is known, the words of each line are put
    // in the order they are read in.
    for (final l in lines) {
      l.arrange(pageRtl);
    }

    // The size of the body is taken from the middle of the page, where the header,
    // the footer and the number of the page are not (they are small and would pull
    // it down); a page with nothing in the middle uses all its lines.
    final middle = [
      for (final l in lines)
        if (l.box.top >= pageH * 0.09 && l.box.bottom <= pageH * 0.88) l,
    ];
    final scale = _bodyScale(middle.isEmpty ? lines : middle);
    final furniture = _takeFurniture(lines, pageH, scale);
    final body = furniture.body;

    // Columns of text are told apart first, so that a table in one column is never
    // joined to the lines of the column next to it; each region is then read on
    // its own (its tables, its order) and a break keeps a paragraph from running
    // from one region into the next.
    final bodyLines = _splitAtGutter(body.lines, scale, pageRtl);
    final ordered = <_Unit>[];
    for (final region in _regions(bodyLines, scale, pageRtl)) {
      final tables = _findTables(region, scale, pageRtl);
      final units = <_Unit>[
        for (final line in region)
          if (!tables.consumed.contains(line)) _Unit.line(line),
        for (final l in tables.left) _Unit.line(l),
        for (final t in tables.tables) _Unit.table(t),
      ];
      if (units.isEmpty) continue;
      if (ordered.isNotEmpty) ordered.add(_Unit.breakUnit());
      ordered.addAll(_xyCut(units, pageW, pageH, scale, pageRtl));
    }
    final flow = _flow(ordered, scale, pageRtl);

    return StructuredPage(
      rtl: pageRtl,
      elements: [
        for (final h in furniture.headers) _furniture(OcrElementKind.header, h),
        ...flow,
        for (final f in furniture.footers) _furniture(OcrElementKind.footer, f),
        for (final n in furniture.numbers)
          _furniture(OcrElementKind.pageNumber, n),
        for (final u in upright)
          OcrElement(
            kind: OcrElementKind.paragraph,
            box: u.box,
            text: u.text,
            rtl: textIsRtl(u.text),
          ),
      ],
    );
  }

  /// The lines that run up or down the page beside its text; none when they are
  /// the most of what is written (then the page itself lies on its side).
  ///
  /// A narrow mark as tall as several lines is one too, whatever its words: the
  /// edge of a photographed page is read as a letter or two, and it would stand in
  /// one row with every line beside it.
  Set<_Line> _uprightLines(List<_Line> lines) {
    if (lines.isEmpty) return const {};
    final heights = [for (final l in lines) l.box.height]..sort();
    final tall = heights[heights.length ~/ 2] * 4;
    final upright = {
      for (final l in lines)
        if (l.isUpright ||
            (l.box.height >= tall && l.box.height >= l.box.width * 3))
          l,
    };
    var letters = 0, turned = 0;
    for (final l in lines) {
      final n = letterCount(l.text);
      letters += n;
      if (upright.contains(l)) turned += n;
    }
    return turned * 2 > letters ? const {} : upright;
  }

  // ------------------------------------------------------------- the columns

  /// The lines of the body in groups that are read one after the other: when the
  /// page is laid out in columns of running text, one group for each column (and
  /// one for each line that crosses them, such as a title), else a single group.
  ///
  /// A gutter counts when it is a clear empty strip from the top of the columns to
  /// their bottom, no more than a few lines cross it, and the lines on both sides
  /// are long, as lines of text are (the cells of a table are short, so the gaps
  /// between its columns are never taken for a gutter).
  List<List<_Line>> _regions(List<_Line> lines, double scale, bool rtl) {
    if (lines.length < 12) return [lines];
    var left = double.infinity, right = 0.0;
    for (final l in lines) {
      left = math.min(left, l.box.left.toDouble());
      right = math.max(right, l.box.right.toDouble());
    }
    final extent = right - left;
    if (extent <= 0) return [lines];
    final minGap = math.max(extent * 0.02, scale * 1.2);

    // The widest empty strip in the middle of the lines.
    final byLeft = [...lines]..sort((a, b) => a.box.left.compareTo(b.box.left));
    var reach = byLeft.first.box.right.toDouble();
    double? gutterFrom, gutterTo;
    var widest = 0.0;
    for (final l in byLeft.skip(1)) {
      final gap = l.box.left - reach;
      final at = (l.box.left - left) / extent;
      if (gap >= minGap && gap > widest && at > 0.2 && at < 0.8) {
        widest = gap;
        gutterFrom = reach;
        gutterTo = l.box.left.toDouble();
      }
      reach = math.max(reach, l.box.right.toDouble());
    }
    if (gutterFrom == null || gutterTo == null) return [lines];

    final onLeft = <_Line>[], onRight = <_Line>[], across = <_Line>[];
    for (final l in lines) {
      if (l.box.right <= gutterFrom + 1) {
        onLeft.add(l);
      } else if (l.box.left >= gutterTo - 1) {
        onRight.add(l);
      } else {
        across.add(l);
      }
    }
    bool longLines(List<_Line> side) {
      final widths = [for (final l in side) l.box.width]..sort();
      return widths[widths.length ~/ 2] >= extent * 0.15;
    }

    double top(List<_Line> ls) =>
        ls.map((l) => l.box.top).reduce(math.min) * 1.0;
    double bottom(List<_Line> ls) =>
        ls.map((l) => l.box.bottom).reduce(math.max) * 1.0;

    if (onLeft.length < 6 ||
        onRight.length < 6 ||
        across.length > 0.12 * lines.length ||
        !longLines(onLeft) ||
        !longLines(onRight)) {
      return [lines];
    }
    final shared =
        math.min(bottom(onLeft), bottom(onRight)) -
        math.max(top(onLeft), top(onRight));
    final shorter = math.min(
      bottom(onLeft) - top(onLeft),
      bottom(onRight) - top(onRight),
    );
    if (shared < shorter * 0.5) return [lines];

    // Bands between the lines that cross: columns, a crossing line, columns...
    across.sort((a, b) => a.box.top.compareTo(b.box.top));
    final cuts = [for (final c in across) c.box.centerY];
    int band(_Line l) {
      var i = 0;
      while (i < cuts.length && l.box.centerY > cuts[i]) {
        i++;
      }
      return i;
    }

    final out = <List<_Line>>[];
    for (var b = 0; b <= cuts.length; b++) {
      final l = [
        for (final x in onLeft)
          if (band(x) == b) x,
      ];
      final r = [
        for (final x in onRight)
          if (band(x) == b) x,
      ];
      final first = rtl ? r : l, second = rtl ? l : r;
      for (final column in [first, second]) {
        if (column.isEmpty) continue;
        // A column can itself be split again (three columns).
        out.addAll(_regions(column, scale, rtl));
      }
      if (b < across.length) out.add([across[b]]);
    }
    return out;
  }

  /// On a page photographed badly the engine sometimes cuts one line across two
  /// columns (the end of a line of the left column and the start of the same row of
  /// the right column are one line), so no line is a line of one column. The words
  /// still stand apart: if, looking at the words alone, there is a clear strip no
  /// word (or hardly one) stands in, from the top of the page to the bottom, the lines
  /// that cross it are cut in two there. Done only when the columns are then found
  /// by [_regions]; otherwise the lines are returned as they are.
  List<_Line> _splitAtGutter(List<_Line> lines, double scale, bool rtl) {
    if (lines.length < 12) return lines;
    final words = [for (final l in lines) ...l.words];
    var left = double.infinity, right = 0.0;
    for (final w in words) {
      left = math.min(left, w.box.left.toDouble());
      right = math.max(right, w.box.right.toDouble());
    }
    final extent = right - left;
    if (extent <= 0) return lines;
    const bin = 4;
    final bins = List<int>.filled((extent / bin).ceil() + 1, 0);
    for (final w in words) {
      final from = ((w.box.left - left) / bin).floor();
      final to = ((w.box.right - 1 - left) / bin).floor();
      for (var i = from; i <= to && i < bins.length; i++) {
        bins[i]++;
      }
    }
    // A few stray words in the strip (noise) do not close it.
    final tolerance = math.max(1, (words.length * 0.01).floor());
    final minGap = math.max(extent * 0.02, scale * 1.2);
    var best = -1, bestFrom = 0;
    var from = -1;
    for (var i = 0; i <= bins.length; i++) {
      final open = i < bins.length && bins[i] <= tolerance;
      if (open && from < 0) from = i;
      if (!open && from >= 0) {
        final width = (i - from) * bin;
        final at = (left + (from + i) / 2 * bin - left) / extent;
        if (width >= minGap && at > 0.2 && at < 0.8 && width > best) {
          best = width;
          bestFrom = from;
        }
        from = -1;
      }
    }
    if (best < 0) return lines;
    final middle = left + bestFrom * bin + best / 2;

    final out = <_Line>[];
    var cut = 0;
    for (final l in lines) {
      final a = [
        for (final w in l.words)
          if (w.box.centerX < middle) w,
      ];
      final b = [
        for (final w in l.words)
          if (w.box.centerX >= middle) w,
      ];
      if (a.isEmpty || b.isEmpty) {
        out.add(l);
        continue;
      }
      cut++;
      for (final part in [a, b]) {
        final box = part.map((w) => w.box).reduce((x, y) => x.union(y));
        final piece = _Line(
          line: OcrLine(words: part, box: box, size: l.line.size),
          paragraph: l.paragraph,
          paragraphRtl: l.paragraphRtl,
          confidence: l.confidence,
        );
        piece.arrange(rtl);
        out.add(piece);
      }
    }
    // Worth it only if the columns are found in what results.
    if (cut < 3 || _regions(out, scale, rtl).length < 2) return lines;
    return out;
  }

  // ------------------------------------------------------------------ the skew

  /// A page photographed a little askew has its lines tilted, and then a short
  /// line on the right and a long line under it overlap in height as if they stood
  /// side by side. The tilt is measured from where the words of the long lines
  /// stand, and every box is moved up or down to undo it (only for the analysis;
  /// nothing stored changes). A page that is straight is returned as it is.
  OcrLayout _straightened(OcrLayout layout) {
    final slopes = <double>[];
    for (final line in layout.lines) {
      if (line.words.length < 4 || line.box.width < layout.width * 0.25) {
        continue;
      }
      final slope = _slopeOf(line.words);
      if (slope != null) slopes.add(slope);
    }
    if (slopes.length < 3) return layout;
    slopes.sort();
    final tilt = slopes[slopes.length ~/ 2];
    // Under a quarter of a degree is a straight page; over ten is not a tilt.
    if (tilt.abs() < 0.004 || tilt.abs() > 0.18) return layout;

    OcrBox up(OcrBox b) {
      final dy = (tilt * b.centerX).round();
      return OcrBox(b.left, b.top - dy, b.right, b.bottom - dy);
    }

    OcrBox union(Iterable<OcrBox> boxes) => boxes.reduce((a, b) => a.union(b));

    return OcrLayout(
      width: layout.width,
      height: layout.height,
      blocks: [
        for (final block in layout.blocks)
          OcrBlockLayout(
            paragraphs: [
              for (final paragraph in block.paragraphs)
                _straightParagraph(paragraph, up, union),
            ],
            box: block.paragraphs.isEmpty
                ? block.box
                : union([
                    for (final p in block.paragraphs)
                      if (p.lines.isNotEmpty)
                        union([for (final l in p.lines) up(l.box)]),
                  ]),
          ),
      ],
    );
  }

  OcrParagraphLayout _straightParagraph(
    OcrParagraphLayout paragraph,
    OcrBox Function(OcrBox) up,
    OcrBox Function(Iterable<OcrBox>) union,
  ) {
    final lines = [
      for (final l in paragraph.lines)
        OcrLine(
          words: [
            for (final w in l.words) OcrWord(w.text, up(w.box), w.confidence),
          ],
          box: l.words.isEmpty
              ? l.box
              : union([for (final w in l.words) up(w.box)]),
          size: l.size,
        ),
    ];
    return OcrParagraphLayout(
      lines: lines,
      box: lines.isEmpty
          ? paragraph.box
          : union([for (final l in lines) l.box]),
      rtl: paragraph.rtl,
    );
  }

  /// The slope (rise over run, y down) of the line through the centres of the
  /// words, or null when they do not lie along one.
  double? _slopeOf(List<OcrWord> words) {
    final n = words.length;
    var sx = 0.0, sy = 0.0, sxx = 0.0, sxy = 0.0;
    for (final w in words) {
      final x = w.box.centerX;
      final y = w.box.centerY;
      sx += x;
      sy += y;
      sxx += x * x;
      sxy += x * y;
    }
    final denominator = n * sxx - sx * sx;
    if (denominator.abs() < 1e-9) return null;
    return (n * sxy - sx * sy) / denominator;
  }

  // ------------------------------------------------------------------ the lines

  List<_Line> _readLines(OcrLayout layout) {
    final out = <_Line>[];
    var paragraphId = 0;
    for (final block in layout.blocks) {
      for (final paragraph in block.paragraphs) {
        paragraphId++;
        for (final line in paragraph.lines) {
          final text = line.text.trim();
          if (text.isEmpty) continue;
          final confidence =
              line.words.fold<double>(0, (a, w) => a + w.confidence) /
              math.max(1, line.words.length);
          // A speck of noise: a stray mark that the engine itself doubts.
          if (letterCount(text) == 0 &&
              text.length <= 2 &&
              confidence < 30 &&
              !RegExp(r'[0-9٠-٩]').hasMatch(text)) {
            continue;
          }
          out.add(
            _Line(
              line: line,
              paragraph: paragraphId,
              paragraphRtl: paragraph.rtl,
              confidence: confidence,
            ),
          );
        }
      }
    }
    return out;
  }

  bool _pageIsRtl(List<_Line> lines) {
    var rtl = 0;
    var ltr = 0;
    for (final l in lines) {
      rtl += l.rtlLetters;
      ltr += l.latinLetters;
    }
    return rtl > ltr;
  }

  /// The size of the letters of the body: the middle of the sizes of the lines,
  /// each counted as many times as it has letters (so that a few large headings
  /// do not move it).
  double _bodyScale(List<_Line> lines) {
    final weighted = <(double, int)>[
      for (final l in lines) (l.scale, math.max(1, letterCount(l.text))),
    ]..sort((a, b) => a.$1.compareTo(b.$1));
    final total = weighted.fold<int>(0, (a, w) => a + w.$2);
    var seen = 0;
    for (final w in weighted) {
      seen += w.$2;
      if (seen * 2 >= total) return w.$1;
    }
    return weighted.last.$1;
  }

  // ------------------------------------------------------------------ furniture

  static final RegExp _pageNumberText = RegExp(
    r'^[\s\-–—_.:|/\\]*(?:(?:page|sayfa|p\.|صفحة|ص)\s*)?([0-9٠-٩]{1,4})(?:\s*(?:of|/|\\|von|من|\-)\s*[0-9٠-٩]{1,4})?[\s\-–—_.:|/\\]*$',
    caseSensitive: false,
  );

  _Furniture _takeFurniture(List<_Line> all, double pageH, double scale) {
    final headers = <_Line>[];
    final footers = <_Line>[];
    final numbers = <_Line>[];
    final top = pageH * 0.09;
    final bottom = pageH * 0.88;
    final body = [...all]..sort((a, b) => a.box.top.compareTo(b.box.top));

    // The number of a page: only a number, near the top or the bottom edge.
    for (final l in [...body]) {
      final near = l.box.bottom <= pageH * 0.12 || l.box.top >= pageH * 0.86;
      if (near && _pageNumberText.hasMatch(l.text) && l.text.length <= 14) {
        numbers.add(l);
        body.remove(l);
      }
    }

    // The header: small lines at the top, set apart from what follows.
    var i = 0;
    while (i < body.length && i < 3) {
      final l = body[i];
      if (l.box.bottom > top || l.scale > scale * 1.15) break;
      final next = i + 1 < body.length ? body[i + 1] : null;
      final gap = next == null ? double.infinity : next.box.top - l.box.bottom;
      if (gap < scale * 0.9) break;
      headers.add(l);
      i++;
    }
    body.removeRange(0, i);

    // The footer: the same at the bottom.
    var j = body.length;
    var taken = 0;
    while (j > 0 && taken < 3) {
      final l = body[j - 1];
      if (l.box.top < bottom || l.scale > scale * 1.15) break;
      final prev = j - 2 >= 0 ? body[j - 2] : null;
      final gap = prev == null ? double.infinity : l.box.top - prev.box.bottom;
      if (gap < scale * 0.9) break;
      footers.insert(0, l);
      j--;
      taken++;
    }
    body.removeRange(j, body.length);

    return _Furniture(
      headers: headers,
      footers: footers,
      numbers: numbers,
      body: _Body(body),
    );
  }

  OcrElement _furniture(OcrElementKind kind, _Line l) =>
      OcrElement(kind: kind, box: l.box, text: l.text, rtl: l.rtl);

  // --------------------------------------------------------------------- tables

  _Tables _findTables(List<_Line> lines, double scale, bool pageRtl) {
    // 1. Each line is cut into cells where its words are far apart: more than the
    // gap between the words of running text on this page.
    final normalGap = _wordGap(lines, scale);
    final segments = <_Segment>[];
    for (final line in lines) {
      segments.addAll(_cut(line, scale, normalGap));
    }
    if (segments.length < 4) return _Tables(const [], {}, const []);

    // 2. Segments that share a row are put together.
    segments.sort((a, b) => a.box.centerY.compareTo(b.box.centerY));
    final rows = <List<_Segment>>[];
    for (final s in segments) {
      if (rows.isNotEmpty) {
        final last = rows.last;
        final box = last.map((x) => x.box).reduce((a, b) => a.union(b));
        if (box.verticalOverlap(s.box) >= 0.5) {
          last.add(s);
          continue;
        }
      }
      rows.add([s]);
    }

    // 3. Runs of rows that have several cells, set one under the other.
    final tables = <_Table>[];
    final consumed = <_Line>{};
    final placed = <_Segment>{};
    var i = 0;
    while (i < rows.length) {
      if (rows[i].length < 2) {
        i++;
        continue;
      }
      var j = i + 1;
      while (j < rows.length &&
          rows[j].length >= 2 &&
          rows[j].map((s) => s.box).reduce((a, b) => a.union(b)).top -
                  rows[j - 1]
                      .map((s) => s.box)
                      .reduce((a, b) => a.union(b))
                      .bottom <=
              scale * 2.4) {
        j++;
      }
      final run = rows.sublist(i, j);
      final table = _tableFrom(run, scale, pageRtl);
      if (table != null) {
        tables.add(table);
        for (final row in run) {
          for (final s in row) {
            consumed.add(s.line);
            placed.add(s);
          }
        }
      }
      i = j;
    }
    // A table takes its lines whole; a piece of one that stood too high or too low
    // for the row is in none of the cells, and is kept as a line of its own.
    final left = [
      for (final s in segments)
        if (consumed.contains(s.line) && !placed.contains(s))
          s.line.part(s.words, s.box)..arrange(pageRtl),
    ];
    return _Tables(tables, consumed, left);
  }

  /// The usual gap between two words of running text on the page: the middle of
  /// the gaps of the lines that have many words (prose), or a share of the size of
  /// the letters when there is no prose.
  double _wordGap(List<_Line> lines, double scale) {
    final gaps = <int>[];
    for (final line in lines) {
      final words = line.line.words;
      if (words.length < 5) continue;
      final sorted = [...words]
        ..sort((a, b) => a.box.left.compareTo(b.box.left));
      for (var k = 1; k < sorted.length; k++) {
        final gap = sorted[k].box.left - sorted[k - 1].box.right;
        if (gap >= 0) gaps.add(gap);
      }
    }
    if (gaps.length < 8) return scale * 0.3;
    gaps.sort();
    return gaps[gaps.length ~/ 2].toDouble();
  }

  /// Cuts one line into the pieces between wide gaps, in reading order.
  List<_Segment> _cut(_Line line, double scale, double normalGap) {
    final words = line.line.words;
    if (words.length < 2) {
      return [_Segment(line, line.box, line.text, words)];
    }
    // The cells are cut by where the words stand.
    // Geometry goes left to right, the text keeps the order it was read in.
    final order = [for (var k = 0; k < words.length; k++) k]
      ..sort((a, b) => words[a].box.left.compareTo(words[b].box.left));
    final gaps = <int>[];
    for (var k = 1; k < order.length; k++) {
      gaps.add(words[order[k]].box.left - words[order[k - 1]].box.right);
    }
    final limit = math.max(scale * 0.95, normalGap * 3.0);
    final groups = <List<int>>[
      [order.first],
    ];
    for (var k = 1; k < order.length; k++) {
      if (gaps[k - 1] >= limit) {
        groups.add([order[k]]);
      } else {
        groups.last.add(order[k]);
      }
    }
    return [
      for (final g in groups)
        _Segment(
          line,
          g.map((k) => words[k].box).reduce((a, b) => a.union(b)),
          _cellText([for (final k in g) words[k]], line.rtl),
          [for (final k in g) words[k]],
        ),
    ];
  }

  /// The text of one cell. A cell of Latin words only is read left to right, even
  /// in an Arabic line; one with Arabic in it, right to left; a cell of numbers
  /// follows the line.
  String _cellText(List<OcrWord> words, bool lineRtl) {
    var rtl = 0;
    var latin = 0;
    for (final w in words) {
      for (final r in w.text.runes) {
        if (isRtlLetter(r)) {
          rtl++;
        } else if (isLatinLetter(r)) {
          latin++;
        }
      }
    }
    final base = rtl > 0 ? true : (latin > 0 ? false : lineRtl);
    return logicalWords(words, base).map((w) => w.text).join(' ');
  }

  _Table? _tableFrom(List<List<_Segment>> run, double scale, bool pageRtl) {
    if (run.length < 2) return null;
    final all = [for (final row in run) ...row];
    // Prose in two columns is not a table: its pieces are long.
    final lengths = [for (final s in all) s.text.length]..sort();
    final median = lengths[lengths.length ~/ 2];
    if (median > 28 || lengths.last > 80) return null;

    // The columns: the places where some piece stands, merged where they touch.
    final spans = [for (final s in all) (s.box.left, s.box.right)]
      ..sort((a, b) => a.$1.compareTo(b.$1));
    final columns = <(int, int)>[];
    for (final span in spans) {
      if (columns.isNotEmpty && span.$1 <= columns.last.$2) {
        columns[columns.length - 1] = (
          columns.last.$1,
          math.max(columns.last.$2, span.$2),
        );
      } else {
        columns.add(span);
      }
    }
    if (columns.length < 2) return null;
    if (run.length == 2 && columns.length < 3) return null;
    // Most rows must use most of the columns.
    final full = run.where((r) => r.length >= columns.length - 1).length;
    if (full < run.length * 0.6) return null;

    if (pageRtl) {
      // The first column is the right one.
      columns.setAll(0, columns.reversed.toList());
    }
    final rows = <List<String>>[];
    OcrBox? box;
    for (final row in run) {
      final cells = List<String>.filled(columns.length, '');
      for (final s in row) {
        var best = 0;
        var bestShare = -1.0;
        for (var c = 0; c < columns.length; c++) {
          final left = math.max(s.box.left, columns[c].$1);
          final right = math.min(s.box.right, columns[c].$2);
          final share = (right - left) / math.max(1, s.box.width);
          if (share > bestShare) {
            bestShare = share;
            best = c;
          }
        }
        cells[best] = cells[best].isEmpty ? s.text : '${cells[best]} ${s.text}';
        box = box == null ? s.box : box.union(s.box);
      }
      rows.add(cells);
    }
    return _Table(rows, box!);
  }

  // ------------------------------------------------------------- reading order

  /// Puts the pieces of the page in reading order by cutting it where it is empty:
  /// across (top part before bottom part) and between columns (the right one first
  /// on a right-to-left page).
  List<_Unit> _xyCut(
    List<_Unit> units,
    double pageW,
    double pageH,
    double scale,
    bool rtl,
  ) {
    if (units.length <= 1) return units;
    final gapX = math.max(pageW * 0.035, scale * 1.4);
    final gapY = math.max(scale * 0.8, 12.0);

    // Between columns.
    final byLeft = [...units]..sort((a, b) => a.box.left.compareTo(b.box.left));
    final groups = <List<_Unit>>[
      [byLeft.first],
    ];
    var right = byLeft.first.box.right;
    for (final u in byLeft.skip(1)) {
      if (u.box.left - right >= gapX) {
        groups.add([u]);
      } else {
        groups.last.add(u);
      }
      right = math.max(right, u.box.right);
    }
    if (groups.length > 1) {
      final ordered = rtl ? groups.reversed.toList() : groups;
      return [for (final g in ordered) ..._xyCut(g, pageW, pageH, scale, rtl)];
    }

    // Across.
    final byTop = [...units]..sort((a, b) => a.box.top.compareTo(b.box.top));
    final bands = <List<_Unit>>[
      [byTop.first],
    ];
    var bottom = byTop.first.box.bottom;
    for (final u in byTop.skip(1)) {
      if (u.box.top - bottom >= gapY) {
        bands.add([u]);
      } else {
        bands.last.add(u);
      }
      bottom = math.max(bottom, u.box.bottom);
    }
    if (bands.length > 1) {
      return [for (final b in bands) ..._xyCut(b, pageW, pageH, scale, rtl)];
    }

    // Neither: lines that share a row are read from the start side.
    final rowsOfLines = <List<_Unit>>[];
    for (final u in byTop) {
      if (rowsOfLines.isNotEmpty &&
          rowsOfLines.last.first.box.verticalOverlap(u.box) >= 0.6) {
        rowsOfLines.last.add(u);
      } else {
        rowsOfLines.add([u]);
      }
    }
    return [
      for (final row in rowsOfLines)
        ...(row..sort(
          (a, b) => rtl
              ? b.box.right.compareTo(a.box.right)
              : a.box.left.compareTo(b.box.left),
        )),
    ];
  }

  // ----------------------------------------------------------------- the flow

  static final RegExp _endsLikeSentence = RegExp(r'[.!?؟،,;]\s*$');
  static final RegExp _numberedTitle = RegExp(r'^[0-9٠-٩]{1,2}[.)]\s');
  static final RegExp _bullet = RegExp(r'^([•·●○▪■◦‣▫∙*+\-–—])\s+(?=\S)');
  static final RegExp _numbered = RegExp(
    r'^(\(?(?:[0-9٠-٩]{1,3}|[A-Za-z])[.)\-:\]،])(?:\s+|(?=[^0-9٠-٩%\s]))(?=\S)',
  );

  List<OcrElement> _flow(List<_Unit> ordered, double scale, bool pageRtl) {
    // The sizes that make a heading.
    final headingSize = scale * 1.2;
    // A heading that is only a little larger than the text (a sub-heading) is told
    // by standing alone: a line of its own in the engine's analysis, short, and not
    // ending like a sentence.
    final inParagraph = <int, int>{};
    for (final u in ordered) {
      final l = u.line;
      if (l != null) {
        inParagraph[l.paragraph] = (inParagraph[l.paragraph] ?? 0) + 1;
      }
    }
    bool subHeading(_Line l) =>
        l.scale >= scale * 1.12 &&
        inParagraph[l.paragraph] == 1 &&
        l.words.length <= 8 &&
        !_endsLikeSentence.hasMatch(l.text) &&
        (_markerOf(l) == null || _numberedTitle.hasMatch(l.text));
    // How far apart the lines of one paragraph stand on this page (from top to
    // top): a bigger step than that is a new paragraph. Documents differ a lot in
    // their line spacing, so it is measured, not assumed.
    final pitch = _linePitch(ordered, scale);
    final columns = _columnsOf(ordered, pageRtl);
    final middle = {
      for (var i = 0; i < ordered.length; i++)
        if (_isMiddleTitle(ordered, i, columns, scale)) ordered[i].line!,
    };
    final chunks = <_Chunk>[];
    _Chunk? current;
    _Line? previous;
    // A bullet the engine read as a letter counts only next to another mark.
    final loneMarks = <_Line, _Marker>{};
    final textLines = [
      for (final u in ordered)
        if (u.line != null) u.line!,
    ];
    for (var i = 0; i < textLines.length; i++) {
      final l = textLines[i];
      if (l.scale >= headingSize || _markerOf(l) != null) continue;
      final weak = _lonelyMark(l, strict: false);
      if (weak == null) continue;
      bool alike(_Line? o) =>
          o != null &&
          (_markerOf(o) != null || _lonelyMark(o, strict: false) != null) &&
          (o.box.left - l.box.left).abs() < scale * 1.5 &&
          (o.box.right - l.box.right).abs() < scale * 6;
      if (alike(i > 0 ? textLines[i - 1] : null) ||
          alike(i + 1 < textLines.length ? textLines[i + 1] : null)) {
        loneMarks[l] = weak;
      }
    }
    for (var i = 0; i < ordered.length; i++) {
      final unit = ordered[i];
      final table = unit.table;
      if (table != null) {
        current = null;
        previous = null;
        chunks.add(_Chunk.table(table));
        continue;
      }
      final line = unit.line;
      if (line == null) {
        // The break between two regions.
        current = null;
        previous = null;
        continue;
      }
      final heading =
          // A stain or a rule read as a sign has a size too, but no letters.
          letterCount(line.text) >= 1 &&
          ((line.scale >= headingSize &&
                  !_runsOn(ordered, i, columns[line], pitch)) ||
              subHeading(line) ||
              middle.contains(line));
      final marker = !heading ? (_markerOf(line) ?? loneMarks[line]) : null;
      var starts = current == null || previous == null;
      if (!starts) {
        final p = previous;
        final step = line.box.top - p.box.top;
        final movedUp = line.box.top < p.box.top - scale * 0.3;
        final unrelated =
            line.box.horizontalOverlap(p.box) < 0.25 &&
            line.box.top - p.box.top < scale * 0.8;
        starts =
            movedUp ||
            unrelated ||
            step > pitch * 1.4 ||
            heading != current.heading ||
            marker != null ||
            (line.paragraph != p.paragraph && step > pitch * 1.15) ||
            _startsByShape(
              p,
              line,
              i + 1 < ordered.length ? ordered[i + 1].line : null,
              columns[line],
              item: current.marker != null,
              pitch: pitch,
              scale: scale,
            ) ||
            (current.heading && (line.scale - p.scale).abs() > scale * 0.15);
      }
      if (starts) {
        current = _Chunk.text(heading: heading, marker: marker);
        chunks.add(current);
      }
      current!.lines.add(line);
      previous = line;
    }

    // The heading levels: the largest size is 1.
    final sizes = <double>[
      for (final c in chunks)
        if (c.kind == _ChunkKind.text && c.heading) c.scale,
    ]..sort((a, b) => b.compareTo(a));
    final levels = <double>[];
    for (final s in sizes) {
      if (levels.isEmpty || levels.last - s > levels.last * 0.12) levels.add(s);
    }

    final out = <OcrElement>[];
    var k = 0;
    while (k < chunks.length) {
      final c = chunks[k];
      if (c.kind == _ChunkKind.table) {
        final t = c.table!;
        out.add(
          OcrElement(
            kind: OcrElementKind.table,
            box: t.box,
            rows: t.rows,
            rtl: pageRtl,
          ),
        );
        k++;
        continue;
      }
      if (c.heading) {
        var level = levels.indexWhere((s) => (c.scale - s).abs() <= s * 0.12);
        level = (level < 0 ? levels.length - 1 : level) + 1;
        out.add(
          OcrElement(
            kind: OcrElementKind.heading,
            box: c.box,
            text: c.text,
            level: math.min(level, 3),
            rtl: textIsRtl(c.text),
          ),
        );
        k++;
        continue;
      }
      if (c.marker != null) {
        // A run of items with markers of the same kind is one list.
        final items = <_Chunk>[c];
        var m = k + 1;
        while (m < chunks.length &&
            chunks[m].kind == _ChunkKind.text &&
            !chunks[m].heading &&
            chunks[m].marker != null &&
            chunks[m].marker!.ordered == c.marker!.ordered) {
          items.add(chunks[m]);
          m++;
        }
        out.add(
          OcrElement(
            kind: OcrElementKind.list,
            box: items.map((i) => i.box).reduce((a, b) => a.union(b)),
            ordered: c.marker!.ordered,
            markers: [for (final i in items) i.marker!.text],
            items: [for (final i in items) i.textWithoutMarker],
            rtl: textIsRtl(items.map((i) => i.text).join(' ')),
          ),
        );
        k = m;
        continue;
      }
      out.add(
        OcrElement(
          kind: OcrElementKind.paragraph,
          box: c.box,
          text: c.text,
          rtl: textIsRtl(c.text),
        ),
      );
      k++;
    }
    return out;
  }

  static final RegExp _endsSentence = RegExp(r'[.!?؟:»”"]\s*$');

  /// Whether [line] is the first line of a new paragraph by the shape of the text
  /// alone, as books and typed documents show it, where the step from line to line
  /// is not enough to tell:
  ///
  ///  * it stands in from the edge the text starts at, the line after it goes back
  ///    to that edge, and the line before it ended its paragraph (it stops short, or
  ///    with a full stop), which the second line of a hanging indent does not follow;
  ///  * or the step to it is a little larger than usual and the line before it stops
  ///    short, or it stands in from the edge.
  bool _startsByShape(
    _Line before,
    _Line line,
    _Line? after,
    _Column? column, {
    required bool item,
    required double pitch,
    required double scale,
  }) {
    if (column == null) return false;
    bool standsIn(_Line l) =>
        column.inset(l) >= scale * 0.9 && column.inset(l) <= scale * 6;
    final beforeIsShort = column.outset(before) >= scale * 2;
    if (!item &&
        standsIn(line) &&
        (after == null || column.inset(after) < scale * 0.5) &&
        (beforeIsShort || _endsSentence.hasMatch(before.text))) {
      return true;
    }
    // By the tops and by the middles: a line without tall letters has a lower top.
    final step = math.min(
      (line.box.top - before.box.top).toDouble(),
      line.box.centerY - before.box.centerY,
    );
    return step > pitch * 1.15 && (beforeIsShort || standsIn(line));
  }

  /// Whether the unit at [i] is a title set in the middle over what follows it: a few
  /// words with much empty space on both sides, alike, over a line of the full width
  /// or a table. It tells the titles that are no larger than the text (`المادة 142`).
  bool _isMiddleTitle(
    List<_Unit> ordered,
    int i,
    Map<_Line, _Column> columns,
    double scale,
  ) {
    final line = ordered[i].line;
    final column = line == null ? null : columns[line];
    if (line == null || column == null) return false;
    final inset = column.inset(line), outset = column.outset(line);
    final space = math.max(scale * 3, column.width * 0.15);
    if (inset < space ||
        outset < space ||
        (inset - outset).abs() > column.width * 0.1 ||
        line.words.length > 8 ||
        letterCount(line.text) < 3 ||
        _endsLikeSentence.hasMatch(line.text) ||
        _markerOf(line) != null) {
      return false;
    }
    if (i + 1 >= ordered.length) return false;
    final next = ordered[i + 1];
    if (next.table != null) return true;
    final under = next.line;
    return under != null &&
        under.box.top > line.box.centerY &&
        under.box.width >= column.width * 0.6;
  }

  /// Whether an Arabic line is a line of running text, however large its letters
  /// seem: their height is measured from the words, and jumps from one line of a
  /// paragraph to the next. It is, when it follows a line of its own paragraph, or
  /// one that fills the column, at the step of the text, or when it fills the
  /// column and is followed so. A title stands further from the text, or is short.
  bool _runsOn(List<_Unit> ordered, int i, _Column? column, double pitch) {
    final line = ordered[i].line!;
    if (line.rtlLetters <= line.latinLetters) return false;
    bool fills(_Line l) => column != null && l.box.width >= column.width * 0.85;
    bool follows(_Line? above, _Line? under) {
      if (above == null || under == null) return false;
      final step = under.box.top - above.box.top;
      return (above.paragraph == under.paragraph || fills(above)) &&
          step > 0 &&
          step <= pitch * 1.15 &&
          above.box.horizontalOverlap(under.box) > 0.5;
    }

    if (i > 0 && follows(ordered[i - 1].line, line)) return true;
    return fills(line) &&
        i + 1 < ordered.length &&
        follows(line, ordered[i + 1].line);
  }

  /// The column each line stands in: the edges the lines of its region start and end
  /// at, taken from the long lines. A region with too few of them has none.
  Map<_Line, _Column> _columnsOf(List<_Unit> ordered, bool rtl) {
    final out = <_Line, _Column>{};
    var run = <_Line>[];
    void close() {
      final lines = run;
      run = [];
      if (lines.length < 3) return;
      final widest = lines.map((l) => l.box.width).reduce(math.max);
      final long = [
        for (final l in lines)
          if (l.box.width >= widest * 0.6) l.box,
      ];
      if (long.length < 3) return;
      int middleOf(Iterable<int> values) {
        final sorted = values.toList()..sort();
        return sorted[sorted.length ~/ 2];
      }

      final column = _Column(
        left: middleOf(long.map((b) => b.left)),
        right: middleOf(long.map((b) => b.right)),
        rtl: rtl,
      );
      for (final l in lines) {
        out[l] = column;
      }
    }

    for (final unit in ordered) {
      if (unit.line != null) {
        run.add(unit.line!);
      } else if (unit.table == null) {
        close();
      }
    }
    close();
    return out;
  }

  /// The usual step from one line of a paragraph to the next on the page: the
  /// median over the pairs of lines the engine put in the same paragraph and that
  /// stand under one another. Without enough pairs, a step of 1.4 times the text.
  double _linePitch(List<_Unit> ordered, double scale) {
    final steps = <double>[];
    _Line? before;
    for (final u in ordered) {
      final l = u.line;
      if (l == null) {
        before = null;
        continue;
      }
      final b = before;
      if (b != null &&
          b.paragraph == l.paragraph &&
          l.box.horizontalOverlap(b.box) > 0.5 &&
          l.box.top > b.box.top &&
          (l.scale - b.scale).abs() < scale * 0.2) {
        steps.add((l.box.top - b.box.top).toDouble());
      }
      before = l;
    }
    if (steps.length < 3) return scale * 1.4;
    steps.sort();
    return steps[steps.length ~/ 2];
  }

  _Marker? _markerOf(_Line line) {
    final text = line.text;
    final b = _bullet.firstMatch(text);
    if (b != null) return _Marker(b.group(1)!, false, b.end);
    final n = _numbered.firstMatch(text);
    if (n != null) {
      final word = n.group(1)!;
      // A single letter followed by a full stop starts many ordinary lines, so a
      // letter counts only with a bracket or a dash.
      final isLetter = RegExp(r'^\(?[A-Za-z][.:]$').hasMatch(word);
      if (!isLetter) return _Marker(word, true, n.end);
    }
    return _lonelyMark(line, strict: true);
  }

  /// A bullet the engine read as some other mark (`»`, `©`, `*`, `٠`...): a first
  /// word that is one or two signs, narrow, with a wider gap after it than there
  /// is between words. With [strict] false a lone letter also counts (the engine
  /// often reads a bullet as `e` or `o`), which the caller allows only when the
  /// lines next to it have the same mark.
  _Marker? _lonelyMark(_Line line, {required bool strict}) {
    final words = line.words;
    if (words.length < 3) return null;
    final start = words.first;
    final t = start.text;
    if (t.isEmpty || t.runes.length > 2) return null;
    final letters = letterCount(t);
    final isSign =
        letters == 0 &&
        !RegExp(r'[0-9]').hasMatch(t) &&
        !(RegExp(r'^[٠-٩]+$').hasMatch(t) && t != '٠');
    final isLetterMark = !strict && letters == 1 && t.runes.length == 1;
    if (!isSign && !isLetterMark) return null;
    if (start.box.width > line.scale * 1.15) return null;
    final next = words[1];
    final gap = line.rtl
        ? start.box.left - next.box.right
        : next.box.left - start.box.right;
    if (gap < line.scale * (strict ? 0.2 : 0.45)) return null;
    return _Marker(t, false, t.length + 1);
  }
}

// ------------------------------------------------------------------ internals

class _Line {
  _Line({
    required this.line,
    required this.paragraph,
    required this.paragraphRtl,
    required this.confidence,
  }) : rtlLetters = _count(line.words, rtl: true),
       latinLetters = _count(line.words, rtl: false) {
    words = line.words;
    text = line.text.trim();
    rtl = rtlLetters > latinLetters;
  }

  final OcrLine line;
  final int paragraph;
  final bool? paragraphRtl;
  final double confidence;

  /// A line of some of its [words] only.
  _Line part(List<OcrWord> words, OcrBox box) => _Line(
    line: OcrLine(words: words, box: box, size: line.size),
    paragraph: paragraph,
    paragraphRtl: paragraphRtl,
    confidence: confidence,
  );

  /// Whether its words stand one over the other: a line printed along the side of
  /// the page. The engine reads those too, and gives their words in order.
  late final bool isUpright = () {
    if (line.words.length < 3 || line.box.height < line.box.width * 3) {
      return false;
    }
    final centres = [for (final w in line.words) w.box.centerY];
    return centres.reduce(math.max) - centres.reduce(math.min) >
        line.box.width * 2;
  }();

  /// The letters of a right-to-left script and the Latin letters of the line.
  final int rtlLetters;
  final int latinLetters;

  /// The words in the order they are read, the text they make, and the direction
  /// the line starts in: set by [arrange].
  late List<OcrWord> words;
  late String text;
  late bool rtl;

  /// Puts the words in reading order. The engine gives lines that mix Arabic and
  /// Latin in a muddled order (the Latin words first, whatever the direction), so
  /// the order is worked out again from where the words stand.
  void arrange(bool pageRtl) {
    if (isUpright) return;
    if (rtlLetters == 0 && latinLetters == 0) {
      rtl = pageRtl;
    } else if (pageRtl) {
      // In a right-to-left page a line that has Arabic in it starts on the right,
      // even when its Latin words (a web address, a name) are the longer part.
      rtl = rtlLetters > 0 && rtlLetters * 4 >= latinLetters;
    } else {
      rtl = rtlLetters > latinLetters;
    }
    words = logicalWords(line.words, rtl);
    text = words.map((w) => w.text).join(' ').trim();
  }

  OcrBox get box => line.box;

  /// The size of its letters in the units of a Latin line. For Latin letters it is
  /// what the engine says (x_size); that estimate is far too jumpy for Arabic
  /// (22 to 46 on lines of one size), so there the height of its words is used,
  /// brought to the same units (an Arabic line is about 1.5 times as tall as a
  /// Latin line of the same size).
  double get scale {
    if (rtl && rtlLetters > 0) return _wordHeight * _arabicToLatin;
    return (line.size ?? line.box.height).toDouble();
  }

  /// The usual height of the words of the line. The height of the whole line is
  /// not used: a photograph taken a little askew tilts a long line, and its box
  /// grows by the tilt (60 px across a page at 2.5 degrees), while a word hardly
  /// changes.
  late final double _wordHeight = _medianWordHeight();

  double _medianWordHeight() {
    final heights = [
      for (final w in line.words)
        if (letterCount(w.text) >= 2) w.box.height,
    ]..sort();
    if (heights.isEmpty) return line.box.height.toDouble();
    return heights[heights.length ~/ 2].toDouble();
  }

  static const double _arabicToLatin = 0.66;

  static int _count(List<OcrWord> words, {required bool rtl}) {
    var n = 0;
    for (final w in words) {
      for (final r in w.text.runes) {
        if (rtl ? isRtlLetter(r) : isLatinLetter(r)) n++;
      }
    }
    return n;
  }
}

/// The words of a line in the order they are read, from where they stand.
///
/// A line is laid out in the direction of its base (right to left for Arabic): its
/// words, taken from the right, are in reading order, except that a run of words
/// of the other script (an English name, a number, a web address) reads the other
/// way round inside it. So: take the words from the start side, and turn each run
/// of words of the other direction back.
List<OcrWord> logicalWords(List<OcrWord> words, bool baseRtl) {
  if (words.length < 2) return words;
  final visual = [...words]
    ..sort((a, b) {
      final c = a.box.left.compareTo(b.box.left);
      return c != 0 ? c : a.box.right.compareTo(b.box.right);
    });
  // 1 right to left, 2 left to right, 0 neither: marks, spaces and numbers. Numbers
  // follow the direction around them, as they do on a page: the groups of a phone
  // number in an Arabic line stand in the order of the line, not turned back.
  int strong(OcrWord w) {
    var rtl = false;
    var ltr = false;
    for (final r in w.text.runes) {
      if (isRtlLetter(r)) rtl = true;
      if (isLatinLetter(r)) ltr = true;
    }
    // A word with Arabic letters is Arabic even if it holds a Latin letter.
    return rtl ? 1 : (ltr ? 2 : 0);
  }

  final base = baseRtl ? 1 : 2;
  final ordered = baseRtl ? visual.reversed.toList() : visual;
  final dirs = [for (final w in ordered) strong(w)];
  // A mark between two words of the same direction goes with them.
  for (var i = 0; i < dirs.length; i++) {
    if (dirs[i] != 0) continue;
    var before = 0;
    for (var k = i - 1; k >= 0; k--) {
      if (dirs[k] != 0) {
        before = dirs[k];
        break;
      }
    }
    var after = 0;
    for (var k = i + 1; k < dirs.length; k++) {
      if (dirs[k] != 0) {
        after = dirs[k];
        break;
      }
    }
    dirs[i] = before != 0 && before == after ? before : base;
  }
  final opposite = baseRtl ? 2 : 1;
  final out = <OcrWord>[];
  var i = 0;
  while (i < ordered.length) {
    if (dirs[i] != opposite) {
      out.add(ordered[i]);
      i++;
      continue;
    }
    var j = i;
    while (j < ordered.length && dirs[j] == opposite) {
      j++;
    }
    out.addAll(ordered.sublist(i, j).reversed);
    i = j;
  }
  return out;
}

/// The edges of a column of text.
class _Column {
  const _Column({required this.left, required this.right, required this.rtl});
  final int left;
  final int right;
  final bool rtl;

  double get width => (right - left).toDouble();

  /// How far [l] stands in from the edge the lines start at, and how far short of
  /// the edge they end at it stops.
  double inset(_Line l) =>
      (rtl ? right - l.box.right : l.box.left - left).toDouble();
  double outset(_Line l) =>
      (rtl ? l.box.left - left : right - l.box.right).toDouble();
}

class _Body {
  _Body(this.lines);
  final List<_Line> lines;
}

class _Furniture {
  _Furniture({
    required this.headers,
    required this.footers,
    required this.numbers,
    required this.body,
  });
  final List<_Line> headers;
  final List<_Line> footers;
  final List<_Line> numbers;
  final _Body body;
}

class _Segment {
  _Segment(this.line, this.box, this.text, this.words);
  final _Line line;
  final OcrBox box;
  final String text;
  final List<OcrWord> words;
}

class _Table {
  _Table(this.rows, this.box);
  final List<List<String>> rows;
  final OcrBox box;
}

class _Tables {
  _Tables(this.tables, this.consumed, this.left);
  final List<_Table> tables;
  final Set<_Line> consumed;

  /// The pieces of the consumed lines that are in no table.
  final List<_Line> left;
}

class _Unit {
  _Unit.line(_Line l) : line = l, table = null, box = l.box;
  _Unit.table(_Table t) : line = null, table = t, box = t.box;

  /// Between two regions: nothing is joined across it.
  _Unit.breakUnit() : line = null, table = null, box = const OcrBox(0, 0, 0, 0);
  final _Line? line;
  final _Table? table;
  final OcrBox box;
}

class _Marker {
  const _Marker(this.text, this.ordered, this.end);
  final String text;
  final bool ordered;

  /// Where the text of the item starts in the line.
  final int end;
}

enum _ChunkKind { text, table }

class _Chunk {
  _Chunk.text({required this.heading, this.marker})
    : kind = _ChunkKind.text,
      table = null;
  _Chunk.table(_Table t)
    : kind = _ChunkKind.table,
      table = t,
      heading = false,
      marker = null;

  final _ChunkKind kind;
  final bool heading;
  final _Marker? marker;
  final _Table? table;
  final List<_Line> lines = [];

  OcrBox get box => lines.map((l) => l.box).reduce((a, b) => a.union(b));

  double get scale =>
      lines.map((l) => l.scale).fold<double>(0, (a, b) => a + b) /
      math.max(1, lines.length);

  /// The lines joined into one text, with a line that ends in a hyphen joined to
  /// the next without a space.
  String get text {
    final buffer = StringBuffer();
    for (var i = 0; i < lines.length; i++) {
      final t = lines[i].text;
      if (i == 0) {
        buffer.write(t);
        continue;
      }
      final soFar = buffer.toString();
      final lowerNext = RegExp(r'^[a-zçğıöşü]').hasMatch(t);
      if (soFar.endsWith('-') &&
          soFar.length > 1 &&
          RegExp(r'[A-Za-zÇĞİÖŞÜçğıöşü]-$').hasMatch(soFar) &&
          lowerNext) {
        buffer
          ..clear()
          ..write(soFar.substring(0, soFar.length - 1))
          ..write(t);
      } else {
        buffer
          ..write(' ')
          ..write(t);
      }
    }
    return buffer.toString();
  }

  String get textWithoutMarker {
    final t = text;
    final m = marker;
    if (m == null) return t;
    return t.substring(math.min(m.end, t.length)).trim();
  }
}
