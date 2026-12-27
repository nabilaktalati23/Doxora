import 'ocr_layout.dart';
import 'script.dart';

/// The second look at the foot of a page.
///
/// The engine's own analysis of a page drops a lone page number (a single digit in
/// an empty strip is taken for a speck), and sometimes the last line. Read alone,
/// as a block of its own, the same strip gives them back. Measured on thirteen
/// pages, the strip pass found every page number (12 of 12) that the first pass
/// had missed on 7 of them, and nothing wrong (see `docs/measurements`).
///
/// This file is the pure half of that: where the strip is, and how what it read
/// is added to the page without repeating anything the first pass found.
class MarginPass {
  const MarginPass._();

  /// The strip starts at this part of the height of the page (the last 12 %).
  static const double bottomStart = 0.88;

  /// The first row of pixels of the strip for a page of [pageHeight].
  static int stripTop(int pageHeight) => (pageHeight * bottomStart).round();

  /// [main] with the lines of [strip] (read from the picture cut at [top], so its
  /// boxes are relative to the cut) added where [main] has no line already.
  ///
  /// A line of the strip is a repeat when it lies, for the most part, over a line
  /// of the first pass; those are left out. Nothing of [main] is changed.
  static OcrLayout merge(OcrLayout main, OcrLayout strip, int top) {
    if (strip.isEmpty) return main;
    final taken = [for (final l in main.lines) l.box];
    final added = <OcrParagraphLayout>[];
    for (final block in strip.blocks) {
      for (final paragraph in block.paragraphs) {
        final fresh = <OcrLine>[];
        for (final line in paragraph.lines) {
          // A line that touches the cut is the half of a line of the page.
          if (line.words.isEmpty || line.box.top <= _cutMargin) continue;
          // What stands at the edge of a photographed page (the dark table, the
          // shadow) is read as noise, with a low confidence and no real word.
          if (!_isReadable(line)) continue;
          final moved = _lineDown(line, top);
          if (_isRepeat(moved.box, taken)) continue;
          fresh.add(moved);
        }
        if (fresh.isEmpty) continue;
        final box = fresh.map((l) => l.box).reduce((a, b) => a.union(b));
        added.add(
          OcrParagraphLayout(lines: fresh, box: box, rtl: paragraph.rtl),
        );
      }
    }
    if (added.isEmpty) return main;
    return OcrLayout(
      width: main.width,
      height: main.height,
      blocks: [
        ...main.blocks,
        for (final p in added) OcrBlockLayout(paragraphs: [p], box: p.box),
      ],
    );
  }

  static const int _cutMargin = 2;

  /// A line of the strip must be read with at least this mean confidence. Measured
  /// on the foot strips of 26 pages: the lines that are really there (page numbers,
  /// footers) 77 to 97, the noise of the edges 0 to 61.
  static const double minConfidence = 65;

  static bool _isReadable(OcrLine line) {
    final mean =
        line.words.fold<double>(0, (a, w) => a + w.confidence) /
        line.words.length;
    if (mean < minConfidence) return false;
    return line.words.any(
      (w) => w.text.runes.any(
        (r) =>
            isRtlLetter(r) ||
            isLatinLetter(r) ||
            (r >= 0xc0 && r < 0x250) ||
            (r >= 0x30 && r <= 0x39),
      ),
    );
  }

  /// A line is a repeat when it stands on the same row as a line the first pass
  /// has, and over it (a page number beside a footer, on the same row but apart,
  /// is not).
  static bool _isRepeat(OcrBox box, List<OcrBox> taken) {
    if (box.width <= 0 || box.height <= 0) return true;
    for (final other in taken) {
      if (box.verticalOverlap(other) >= 0.4 &&
          box.horizontalOverlap(other) > 0) {
        return true;
      }
    }
    return false;
  }

  static OcrLine _lineDown(OcrLine line, int dy) => OcrLine(
    words: [
      for (final w in line.words)
        OcrWord(w.text, _down(w.box, dy), w.confidence),
    ],
    box: _down(line.box, dy),
    size: line.size,
  );

  static OcrBox _down(OcrBox b, int dy) =>
      OcrBox(b.left, b.top + dy, b.right, b.bottom + dy);
}
