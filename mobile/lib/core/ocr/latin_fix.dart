import 'dart:math' as math;

import 'ocr_layout.dart';
import 'script.dart';

/// Arabic letters read as Latin ones, and the second reading that corrects them.
///
/// With Arabic and English chosen together, the engine sometimes turns Arabic
/// words into Latin letters (`شهراً` read as `Ips`, a whole phrase read as
/// `ter? ay wl ie`). On five real scanned pages of old Arabic print it wrote 500
/// Latin letters among 3,010 Arabic ones and read 34 % of the characters wrong;
/// reading the same pages again with Latin letters forbidden gave 20 % and no Latin
/// letter (`docs/measurements/p9b-ocr-layout/real/`).
///
/// A genuine Latin word inside an Arabic line (a name, an address, a code) is read
/// with a fair confidence, and when the Latin letters are forbidden the engine has
/// nothing to say about it (its confidence falls to a quarter or less). A wrong Latin
/// word is a doubt that the second reading usually settles (it reads Arabic there
/// with a confidence as high or higher).
///
/// So the page is read a second time with the Latin letters forbidden. Both readings
/// cut the same picture into the same lines, so each line is set beside its own line of
/// the other reading (never beside whatever words stand near it: the box of a line can
/// reach over the row under it, and then the words of two rows were mixed and repeated).
/// The Arabic comes from the second reading, the genuine Latin from the first.
class LatinFix {
  const LatinFix._();

  /// Below this confidence (0 to 100) a Latin word in an Arabic line is doubted.
  static const double doubtBelow = 85;

  /// A Latin word is kept when the second reading's confidence on it is below this
  /// share of the first reading's (genuine words measured 0 to 0.25, wrong ones
  /// mostly 0.4 and over), unless the first reading itself was this unsure of it.
  static const double keepBelowShare = 0.4;
  static const double hopelessBelow = 50;

  /// Whether [layout] is worth a second reading: it has a line with Arabic letters
  /// and a doubted Latin word.
  static bool isNeeded(OcrLayout layout) =>
      layout.lines.any((l) => _hasArabic(l) && l.words.any(_isDoubted));

  /// Two boxes are the same line of the page when they share at least this part of
  /// the area they cover together.
  static const double sameLineShare = 0.3;

  /// The page as the two readings give it together: [first] as it is when nothing in
  /// it is doubted, else line by line the better of [first] and [second] (the same
  /// picture read with the Latin letters forbidden).
  static OcrLayout merge(OcrLayout first, OcrLayout second) {
    if (!isNeeded(first)) return first;
    final ones = first.lines.toList();
    final partnerOf = _pairs(ones, second.lines.toList());
    if (partnerOf.isEmpty) return first;

    final kept = <OcrBox>[];
    final blocks = <OcrBlockLayout>[];
    for (final block in second.blocks) {
      final paragraphs = <OcrParagraphLayout>[];
      for (final paragraph in block.paragraphs) {
        final lines = <OcrLine>[
          for (final line in paragraph.lines) _better(partnerOf[line], line),
        ];
        kept.addAll(lines.map((l) => l.box));
        paragraphs.add(
          OcrParagraphLayout(
            lines: lines,
            box: paragraph.box,
            rtl: paragraph.rtl,
          ),
        );
      }
      blocks.add(OcrBlockLayout(paragraphs: paragraphs, box: block.box));
    }
    // A line only the first reading has stays, unless something was read in its place
    // (told by its words: its box can reach over other rows).
    final paired = partnerOf.values.toSet();
    for (final line in ones) {
      if (paired.contains(line)) continue;
      final covered = line.words.where((w) => kept.any((b) => _isIn(w, b)));
      if (covered.length * 2 >= line.words.length) continue;
      blocks.add(
        OcrBlockLayout(
          paragraphs: [
            OcrParagraphLayout(lines: [line], box: line.box),
          ],
          box: line.box,
        ),
      );
    }
    return OcrLayout(width: first.width, height: first.height, blocks: blocks);
  }

  /// For each line of [twos], its own line among [ones]: the closest pairs first,
  /// each line used once.
  static Map<OcrLine, OcrLine> _pairs(List<OcrLine> ones, List<OcrLine> twos) {
    final candidates = <(double, OcrLine, OcrLine)>[];
    for (final one in ones) {
      for (final two in twos) {
        final shared = _shared(one.box, two.box);
        if (shared <= 0) continue;
        final share = shared / (_area(one.box) + _area(two.box) - shared);
        if (share >= sameLineShare) candidates.add((share, one, two));
      }
    }
    candidates.sort((a, b) => b.$1.compareTo(a.$1));
    final used = <OcrLine>{};
    final pairs = <OcrLine, OcrLine>{};
    for (final (_, one, two) in candidates) {
      if (pairs.containsKey(two) || !used.add(one)) continue;
      pairs[two] = one;
    }
    return pairs;
  }

  /// One line out of its two readings.
  static OcrLine _better(OcrLine? one, OcrLine two) {
    if (one == null) return two;
    final latin = [
      for (final w in one.words)
        if (_isLatinWord(w)) w,
    ];
    if (latin.isEmpty) {
      // The same alphabet twice: the reading the engine is surer of.
      return _confidence(one.words) >= _confidence(two.words) ? one : two;
    }
    // The second reading must have read most of what the first reading read as
    // Arabic: a line it lost is not a better line.
    final before = _arabicLetters(one.words);
    if (_arabicLetters(two.words) * 2 < before) return one;

    final genuine = <OcrWord, List<OcrWord>>{};
    for (final w in latin) {
      final over = [
        for (final c in two.words)
          if (c.box.centerX >= w.box.left && c.box.centerX <= w.box.right) c,
      ];
      final sure = w.confidence >= doubtBelow;
      final matched =
          over.isNotEmpty && _confidence(over) >= w.confidence * keepBelowShare;
      if (sure || (w.confidence >= hopelessBelow && !matched)) {
        genuine[w] = over;
      }
    }
    if (genuine.isEmpty) return two;
    // A line of English on an Arabic page: whole, as it was read.
    if (before == 0 && genuine.length * 2 >= latin.length) return one;

    final words = [...two.words];
    for (final entry in genuine.entries) {
      words
        ..removeWhere(entry.value.contains)
        ..add(entry.key);
    }
    return OcrLine(words: words, box: one.box, size: one.size);
  }

  static bool _isIn(OcrWord w, OcrBox b) =>
      w.box.centerX >= b.left &&
      w.box.centerX <= b.right &&
      w.box.centerY >= b.top &&
      w.box.centerY <= b.bottom;

  static double _area(OcrBox b) => b.width * b.height * 1.0;

  static double _shared(OcrBox a, OcrBox b) {
    final width = math.min(a.right, b.right) - math.max(a.left, b.left);
    final height = math.min(a.bottom, b.bottom) - math.max(a.top, b.top);
    return width <= 0 || height <= 0 ? 0 : width * height * 1.0;
  }

  static double _confidence(List<OcrWord> words) => words.isEmpty
      ? 0
      : words.fold<double>(0, (a, w) => a + w.confidence) / words.length;

  static int _arabicLetters(Iterable<OcrWord> words) {
    var n = 0;
    for (final w in words) {
      for (final r in w.text.runes) {
        if (isRtlLetter(r)) n++;
      }
    }
    return n;
  }

  static bool _isLatinWord(OcrWord word) {
    var latin = false;
    for (final r in word.text.runes) {
      if (isRtlLetter(r)) return false;
      if (isLatinLetter(r)) latin = true;
    }
    return latin;
  }

  static bool _isDoubted(OcrWord word) =>
      word.confidence < doubtBelow && _isLatinWord(word);

  static bool _hasArabic(OcrLine line) => _arabicLetters(line.words) > 0;
}
