// A reader of PDFs for the tests: it shares no code with the writer
// (core/pdf) and reads a file the way a viewer starts, from the end: startxref,
// the table, the catalog, the page tree, each page, its picture and its stream.
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

class ReadImage {
  ReadImage(this.width, this.height, this.colorSpace, this.bytes);

  final int width;
  final int height;
  final String colorSpace;
  final Uint8List bytes;
}

class ReadPage {
  ReadPage({
    required this.mediaBox,
    required this.rotate,
    required this.content,
    required this.image,
  });

  /// [x0, y0, x1, y1] of the page before it is turned.
  final List<double> mediaBox;
  final int rotate;
  final String content;
  final ReadImage image;

  double get boxWidth => mediaBox[2] - mediaBox[0];
  double get boxHeight => mediaBox[3] - mediaBox[1];

  /// The page as it is shown.
  double get shownWidth => rotate % 180 == 0 ? boxWidth : boxHeight;
  double get shownHeight => rotate % 180 == 0 ? boxHeight : boxWidth;

  /// Where the picture lies on the shown page: the corners of the stored
  /// picture (top left, top right, bottom right, bottom left, as the file
  /// stores them), in points from the bottom left of the shown page.
  List<math.Point<double>> shownCorners() {
    // The content: "q w 0 0 h x y cm /Im0 Do Q", the picture upright on the
    // page before it is turned.
    final n = RegExp(r'-?\d+(?:\.\d+)?')
        .allMatches(content.replaceAll('/Im0', ''))
        .map((m) => double.parse(m[0]!))
        .toList();
    if (n.length != 6 || n[1] != 0 || n[2] != 0) {
      throw StateError('unexpected content: $content');
    }
    math.Point<double> onPage(math.Point<double> p) =>
        math.Point(n[0] * p.x + n[4], n[3] * p.y + n[5]);

    // A page turned clockwise by [rotate]: turn about the middle of the box,
    // then move the middle to the middle of the shown page.
    final cx = boxWidth / 2, cy = boxHeight / 2;
    final angle = -rotate * math.pi / 180; // clockwise is negative, y up
    final cos = math.cos(angle), sin = math.sin(angle);
    math.Point<double> shown(math.Point<double> p) {
      final dx = p.x - cx, dy = p.y - cy;
      return math.Point(
        dx * cos - dy * sin + shownWidth / 2,
        dx * sin + dy * cos + shownHeight / 2,
      );
    }

    // The stored picture's top left is (0, 1) of its unit square.
    return [
      for (final p in const [(0.0, 1.0), (1.0, 1.0), (1.0, 0.0), (0.0, 0.0)])
        shown(onPage(math.Point(p.$1, p.$2))),
    ];
  }
}

class ReadPdf {
  ReadPdf({
    required this.pages,
    required this.title,
    required this.producer,
    required this.text,
    required this.size,
  });

  final List<ReadPage> pages;
  final String? title;
  final String? producer;

  /// Everything outside the pictures' streams, as text.
  final String text;
  final int size;
}

/// Reads [bytes] as a viewer would, and throws a [StateError] naming the first
/// thing that is not as a PDF must be.
ReadPdf readPdf(Uint8List bytes) {
  final s = latin1.decode(bytes);
  Never bad(String why) => throw StateError('not a PDF: $why');

  if (!s.startsWith('%PDF-1.')) bad('no header');
  final secondLine = s.substring(s.indexOf('\n') + 1, s.indexOf('\n', 9));
  if (secondLine.codeUnits.every((c) => c < 128)) {
    bad('no binary comment after the header');
  }
  if (!s.endsWith('%%EOF\n')) bad('does not end with %%EOF');

  final start = s.lastIndexOf('startxref');
  final xrefAt = int.parse(
    RegExp(r'startxref\n(\d+)\n').firstMatch(s.substring(start))![1]!,
  );
  final header = RegExp(r'^xref\n0 (\d+)\n').firstMatch(s.substring(xrefAt));
  if (header == null) bad('no xref table at startxref');
  final count = int.parse(header[1]!);
  final offsets = <int>[];
  var at = xrefAt + header[0]!.length;
  for (var n = 0; n < count; n++) {
    final e = s.substring(at, at + 20);
    if (!RegExp(r'^\d{10} \d{5} [nf] \n$').hasMatch(e)) bad('xref entry $n');
    if ((e[17] == 'f') != (n == 0)) bad('xref entry $n: free or in use');
    offsets.add(int.parse(e.substring(0, 10)));
    at += 20;
  }
  final trailer = s.substring(at, start);
  if (!trailer.startsWith('trailer\n')) bad('no trailer');
  if (int.parse(RegExp(r'/Size (\d+)').firstMatch(trailer)![1]!) != count) {
    bad('trailer /Size');
  }
  final rootNo = int.parse(RegExp(r'/Root (\d+) 0 R').firstMatch(trailer)![1]!);
  final infoMatch = RegExp(r'/Info (\d+) 0 R').firstMatch(trailer);

  final streams = <int, ({int from, int to})>{};

  // The text of object [n]: its dictionary, and where its stream is if it has one.
  String dict(int n) {
    final head = '$n 0 obj\n';
    final o = offsets[n];
    if (!s.startsWith(head, o)) bad('object $n is not at offset $o');
    final bodyStart = o + head.length;
    final stream = s.indexOf('stream\n', bodyStart);
    final end = s.indexOf('endobj', bodyStart);
    if (stream >= 0 && stream < end) {
      final text = s.substring(bodyStart, stream);
      final length = int.parse(RegExp(r'/Length (\d+)').firstMatch(text)![1]!);
      final from = stream + 7;
      if (!s.startsWith('\nendstream\nendobj\n', from + length)) {
        bad('object $n: the stream is not /Length long');
      }
      streams[n] = (from: from, to: from + length);
      return text;
    }
    if (end < 0 || !s.startsWith('endobj\n', end)) bad('object $n has no end');
    return s.substring(bodyStart, end);
  }

  final catalog = dict(rootNo);
  if (!catalog.contains('/Type /Catalog')) bad('the root is not a catalog');
  final pagesNo = int.parse(
    RegExp(r'/Pages (\d+) 0 R').firstMatch(catalog)![1]!,
  );
  final tree = dict(pagesNo);
  final kids = RegExp(r'(\d+) 0 R')
      .allMatches(RegExp(r'/Kids \[([^\]]*)\]').firstMatch(tree)![1]!)
      .toList();
  if (int.parse(RegExp(r'/Count (\d+)').firstMatch(tree)![1]!) != kids.length) {
    bad('/Count does not match /Kids');
  }

  final pages = <ReadPage>[];
  for (final kid in kids) {
    final page = dict(int.parse(kid[1]!));
    if (!page.contains('/Type /Page ')) bad('a kid is not a page');
    if (int.parse(RegExp(r'/Parent (\d+) 0 R').firstMatch(page)![1]!) !=
        pagesNo) {
      bad('a page has another parent');
    }
    final box = RegExp(r'/MediaBox \[([^\]]*)\]')
        .firstMatch(page)![1]!
        .trim()
        .split(RegExp(r'\s+'))
        .map(double.parse)
        .toList();
    final rotate = int.parse(
      RegExp(r'/Rotate (\d+)').firstMatch(page)?[1] ?? '0',
    );
    final contentNo = int.parse(
      RegExp(r'/Contents (\d+) 0 R').firstMatch(page)![1]!,
    );
    final imageNo = int.parse(RegExp(r'/Im0 (\d+) 0 R').firstMatch(page)![1]!);
    dict(contentNo);
    final c = streams[contentNo]!;
    final content = s.substring(c.from, c.to);
    final image = dict(imageNo);
    if (!image.contains('/Subtype /Image') ||
        !image.contains('/Filter /DCTDecode') ||
        !image.contains('/BitsPerComponent 8')) {
      bad('picture $imageNo is not an 8-bit DCT image');
    }
    final r = streams[imageNo]!;
    pages.add(
      ReadPage(
        mediaBox: box,
        rotate: rotate,
        content: content,
        image: ReadImage(
          int.parse(RegExp(r'/Width (\d+)').firstMatch(image)![1]!),
          int.parse(RegExp(r'/Height (\d+)').firstMatch(image)![1]!),
          RegExp(r'/ColorSpace (/\w+)').firstMatch(image)![1]!,
          Uint8List.sublistView(bytes, r.from, r.to),
        ),
      ),
    );
  }

  // Everything but the pictures' bytes, for what must not be in the file.
  var last = 0;
  final text = StringBuffer();
  for (final r
      in streams.entries.toList()
        ..sort((a, b) => a.value.from.compareTo(b.value.from))) {
    text.write(s.substring(last, r.value.from));
    last = r.value.to;
  }
  text.write(s.substring(last));

  String? title, producer;
  if (infoMatch != null) {
    final info = dict(int.parse(infoMatch[1]!));
    final hex = RegExp(r'/Title <([0-9A-Fa-f]*)>').firstMatch(info)?[1];
    if (hex != null) {
      if (!hex.toUpperCase().startsWith('FEFF')) bad('title without a BOM');
      title = String.fromCharCodes([
        for (var i = 4; i < hex.length; i += 4)
          int.parse(hex.substring(i, i + 4), radix: 16),
      ]);
    }
    producer = RegExp(r'/Producer \(([^)]*)\)').firstMatch(info)?[1];
  }
  return ReadPdf(
    pages: pages,
    title: title,
    producer: producer,
    text: text.toString(),
    size: bytes.length,
  );
}
