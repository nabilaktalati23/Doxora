import 'package:document_app/core/ocr/ocr_layout.dart';

/// Reads the hOCR that Tesseract writes (`getHOCRText`) into an [OcrLayout]: the
/// blocks, paragraphs, lines and words of the page with their boxes and the
/// confidence of each word.
///
/// hOCR is HTML with the geometry in the `title` of each element
/// (`bbox 10 20 300 44; x_wconf 93`). Only what Tesseract itself writes is read:
/// `ocr_page`, `ocr_carea`, `ocr_par`, any line class (`ocr_line`, `ocr_header`,
/// `ocr_caption`, `ocr_textfloat`) and `ocrx_word`; the rest (pictures,
/// separators) is skipped. It never throws: what cannot be understood is left
/// out, and a text that is not hOCR gives an empty layout.
OcrLayout parseHocr(String source, {int? pageWidth, int? pageHeight}) {
  final tag = RegExp(r'<(/?)([a-zA-Z][a-zA-Z0-9]*)([^>]*?)(/?)>', dotAll: true);
  final stack = <_Open>[];
  var width = pageWidth ?? 0;
  var height = pageHeight ?? 0;

  final blocks = <_BlockBuilder>[];
  _BlockBuilder? block;
  _ParagraphBuilder? paragraph;
  _LineBuilder? line;
  _WordBuilder? word;

  void closeWord() {
    final w = word;
    word = null;
    if (w == null) return;
    final text = _withoutDirectionMarks(_unescape(w.text.toString())).trim();
    if (text.isEmpty || w.box == null) return;
    (line ??= _LineBuilder(
      null,
      null,
    )).words.add(OcrWord(text, w.box!, w.confidence));
  }

  void closeLine() {
    closeWord();
    final l = line;
    line = null;
    if (l == null || l.words.isEmpty) return;
    final box = l.box ?? _union(l.words.map((w) => w.box));
    (paragraph ??= _ParagraphBuilder(
      null,
      null,
    )).lines.add(OcrLine(words: l.words, box: box, size: l.size));
  }

  void closeParagraph() {
    closeLine();
    final p = paragraph;
    paragraph = null;
    if (p == null || p.lines.isEmpty) return;
    final box = p.box ?? _union(p.lines.map((l) => l.box));
    (block ??= _BlockBuilder(
      null,
    )).paragraphs.add(OcrParagraphLayout(lines: p.lines, box: box, rtl: p.rtl));
  }

  void closeBlock() {
    closeParagraph();
    final b = block;
    block = null;
    if (b == null || b.paragraphs.isEmpty) return;
    final box = b.box ?? _union(b.paragraphs.map((p) => p.box));
    blocks.add(b..finalBox = box);
  }

  var cursor = 0;
  for (final match in tag.allMatches(source)) {
    // The text between tags belongs to the word that is open.
    if (match.start > cursor && word != null) {
      word!.text.write(source.substring(cursor, match.start));
    }
    cursor = match.end;
    final closing = match.group(1) == '/';
    final name = match.group(2)!.toLowerCase();
    final attrs = match.group(3) ?? '';
    final selfClosing = match.group(4) == '/' || _void.contains(name);

    if (closing) {
      // Close up to the element this ends.
      final at = stack.lastIndexWhere((e) => e.name == name);
      if (at < 0) continue;
      while (stack.length > at) {
        final done = stack.removeLast();
        switch (done.role) {
          case _Role.word:
            closeWord();
          case _Role.line:
            closeLine();
          case _Role.paragraph:
            closeParagraph();
          case _Role.block:
            closeBlock();
          case _Role.other:
            break;
        }
      }
      continue;
    }

    final classes = _attr(attrs, 'class') ?? '';
    final title = _attr(attrs, 'title') ?? '';
    var role = _Role.other;
    if (classes.contains('ocr_page')) {
      final box = _bbox(title);
      if (box != null && width == 0) {
        width = box.right;
        height = box.bottom;
      }
    } else if (classes.contains('ocr_carea')) {
      closeBlock();
      block = _BlockBuilder(_bbox(title));
      role = _Role.block;
    } else if (classes.contains('ocr_par')) {
      closeParagraph();
      final dir = _attr(attrs, 'dir');
      paragraph = _ParagraphBuilder(
        _bbox(title),
        dir == 'rtl'
            ? true
            : dir == 'ltr'
            ? false
            : null,
      );
      role = _Role.paragraph;
    } else if (classes.contains('ocrx_word')) {
      closeWord();
      word = _WordBuilder(_bbox(title), _number(title, 'x_wconf') ?? 0);
      role = _Role.word;
    } else if (RegExp(r'ocr_(line|header|caption|textfloat)')
        .hasMatch(classes)) {
      closeLine();
      line = _LineBuilder(_bbox(title), _number(title, 'x_size')?.round());
      role = _Role.line;
    }
    if (!selfClosing) stack.add(_Open(name, role));
  }
  // What is still open when the text ends.
  closeBlock();

  if (width == 0 || height == 0) {
    for (final b in blocks) {
      width = width < b.finalBox.right ? b.finalBox.right : width;
      height = height < b.finalBox.bottom ? b.finalBox.bottom : height;
    }
  }
  return OcrLayout(
    width: width,
    height: height,
    blocks: [
      for (final b in blocks)
        OcrBlockLayout(paragraphs: b.paragraphs, box: b.finalBox),
    ],
  );
}

enum _Role { block, paragraph, line, word, other }

class _Open {
  const _Open(this.name, this.role);
  final String name;
  final _Role role;
}

class _BlockBuilder {
  _BlockBuilder(this.box);
  final OcrBox? box;
  final List<OcrParagraphLayout> paragraphs = [];
  late OcrBox finalBox;
}

class _ParagraphBuilder {
  _ParagraphBuilder(this.box, this.rtl);
  final OcrBox? box;
  final bool? rtl;
  final List<OcrLine> lines = [];
}

class _LineBuilder {
  _LineBuilder(this.box, this.size);
  final OcrBox? box;
  final int? size;
  final List<OcrWord> words = [];
}

class _WordBuilder {
  _WordBuilder(this.box, this.confidence);
  final OcrBox? box;
  final double confidence;
  final StringBuffer text = StringBuffer();
}

const _void = {'br', 'img', 'hr', 'meta', 'link', 'input'};

OcrBox _union(Iterable<OcrBox> boxes) {
  OcrBox? all;
  for (final b in boxes) {
    all = all == null ? b : all.union(b);
  }
  return all ?? const OcrBox(0, 0, 0, 0);
}

String? _attr(String attrs, String name) {
  final m = RegExp('(?:^|\\s)$name\\s*=\\s*(?:"([^"]*)"|\'([^\']*)\')')
      .firstMatch(attrs);
  return m == null ? null : (m.group(1) ?? m.group(2));
}

OcrBox? _bbox(String title) {
  final m = RegExp(r'bbox\s+(-?\d+)\s+(-?\d+)\s+(-?\d+)\s+(-?\d+)')
      .firstMatch(title);
  if (m == null) return null;
  return OcrBox(
    int.parse(m.group(1)!),
    int.parse(m.group(2)!),
    int.parse(m.group(3)!),
    int.parse(m.group(4)!),
  );
}

double? _number(String title, String key) {
  final m = RegExp('$key\\s+(-?[0-9.]+)').firstMatch(title);
  return m == null ? null : double.tryParse(m.group(1)!);
}

String _unescape(String text) {
  if (!text.contains('&')) return text;
  return text.replaceAllMapped(
    RegExp(r'&(#x[0-9a-fA-F]+|#[0-9]+|[a-zA-Z]+);'),
    (m) {
      final e = m.group(1)!;
      if (e.startsWith('#x')) {
        return String.fromCharCode(int.parse(e.substring(2), radix: 16));
      }
      if (e.startsWith('#')) {
        return String.fromCharCode(int.parse(e.substring(1)));
      }
      return switch (e) {
        'amp' => '&',
        'lt' => '<',
        'gt' => '>',
        'quot' => '"',
        'apos' => "'",
        'nbsp' => ' ',
        _ => m.group(0)!,
      };
    },
  );
}

/// Tesseract puts invisible marks of direction (left-to-right and right-to-left
/// marks, embeddings and isolates) at the ends of words. They say nothing the
/// letters do not, and they are not part of the text of a word.
String _withoutDirectionMarks(String text) {
  final out = StringBuffer();
  for (final rune in text.runes) {
    final mark =
        rune == 0x200E ||
        rune == 0x200F ||
        rune == 0x061C ||
        (rune >= 0x202A && rune <= 0x202E) ||
        (rune >= 0x2066 && rune <= 0x2069);
    if (!mark) out.writeCharCode(rune);
  }
  return out.toString();
}
