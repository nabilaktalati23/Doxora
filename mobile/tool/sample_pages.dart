// Made-up document pictures for the preview sheet (tool/component_check.dart):
// an English letter, an invoice, an Arabic contract and a landscape receipt.
//
// They are drawn here, with the app's own typeface, and encoded as PNG, so they
// go through the same image decoding as a real document picture without an
// image file in the project (no assets entry, no dependency, no network). Only
// for looking at the thumbnails; real pictures come from the documents of a
// later phase.
import 'dart:ui' as ui;

import 'package:document_app/core/design/tokens.g.dart';
import 'package:document_app/core/design/typography.dart';
import 'package:material_ui/material_ui.dart';

/// One made-up page: the decoded picture and the PNG the thumbnails show.
class SamplePage {
  const SamplePage({
    required this.name,
    required this.image,
    required this.provider,
  });

  final String name;
  final ui.Image image;
  final MemoryImage provider;
}

/// The four pages.
class SamplePages {
  const SamplePages({
    required this.english,
    required this.invoice,
    required this.arabic,
    required this.receipt,
  });

  /// A letter in English, left to right, text hanging from the left.
  final SamplePage english;

  /// An invoice with a table, left to right.
  final SamplePage invoice;

  /// A contract in Arabic, right to left, text hanging from the right.
  final SamplePage arabic;

  /// A wide receipt, so a thumbnail has to crop its sides.
  final SamplePage receipt;

  List<SamplePage> get all => [english, invoice, arabic, receipt];
}

/// The portrait pages are 420 by 594 (the shape of an A4 sheet); the receipt is
/// that turned on its side. None is 3 by 4, the shape of a thumbnail, so the
/// thumbnail has to crop each of them.
const samplePortrait = Size(420, 594);
const sampleLandscape = Size(594, 420);

Future<SamplePages>? _pages;

/// Draws the four pages once and keeps them.
Future<SamplePages> renderSamplePages() => _pages ??= _render();

Future<SamplePages> _render() async {
  final en = DoxoraTextStyles(arabic: false);
  final ar = DoxoraTextStyles(arabic: true);
  return SamplePages(
    english: await _draw('english', samplePortrait, (canvas, size) {
      _letter(canvas, size, en);
    }),
    invoice: await _draw('invoice', samplePortrait, (canvas, size) {
      _invoice(canvas, size, en);
    }),
    arabic: await _draw('arabic', samplePortrait, (canvas, size) {
      _contract(canvas, size, ar);
    }),
    receipt: await _draw('receipt', sampleLandscape, (canvas, size) {
      _receipt(canvas, size, en);
    }),
  );
}

Future<SamplePage> _draw(
  String name,
  Size size,
  void Function(Canvas canvas, Size size) paint,
) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder, Offset.zero & size);
  canvas.drawRect(Offset.zero & size, Paint()..color = DoxoraPalette.neutral0);
  paint(canvas, size);
  final image = await recorder.endRecording().toImage(
    size.width.round(),
    size.height.round(),
  );
  final png = await image.toByteData(format: ui.ImageByteFormat.png);
  return SamplePage(
    name: name,
    image: image,
    provider: MemoryImage(png!.buffer.asUint8List()),
  );
}

const _margin = 36.0;

/// Paints [text] in a box [width] wide at [at]; with [rtl] the lines hang from
/// the right edge of the box, otherwise from the left. Returns its height.
double _text(
  Canvas canvas,
  String text,
  Offset at,
  TextStyle style, {
  required double width,
  bool rtl = false,
  TextAlign align = TextAlign.start,
}) {
  final painter = TextPainter(
    text: TextSpan(text: text, style: style),
    textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
    textAlign: align,
  )..layout(minWidth: width, maxWidth: width);
  painter.paint(canvas, at);
  return painter.height;
}

TextStyle _body(DoxoraTextStyles styles, {double size = 14}) => styles.body
    .copyWith(fontSize: size, height: 1.55, color: DoxoraPalette.neutral900);

TextStyle _heading(DoxoraTextStyles styles, {double size = 26}) =>
    styles.title.copyWith(
      fontSize: size,
      height: 1.3,
      fontWeight: DoxoraFontWeights.semibold,
      color: DoxoraPalette.petrol800,
    );

/// Lines of text one under the other, each as long as it is, so the side the
/// text hangs from shows.
void _lines(
  Canvas canvas,
  List<String> lines,
  double top,
  double width,
  TextStyle style, {
  bool rtl = false,
}) {
  var y = top;
  for (final line in lines) {
    y += _text(
      canvas,
      line.isEmpty ? ' ' : line,
      Offset(_margin, y),
      style,
      width: width,
      rtl: rtl,
    );
  }
}

void _letter(Canvas canvas, Size size, DoxoraTextStyles styles) {
  final width = size.width - 2 * _margin;
  _text(
    canvas,
    'Rental agreement',
    const Offset(_margin, 40),
    _heading(styles),
    width: width,
  );
  canvas.drawRect(
    const Rect.fromLTWH(_margin, 84, 90, 3),
    Paint()..color = DoxoraPalette.marker500,
  );
  _lines(
    canvas,
    const [
      'This agreement is made on 1 March 2026',
      'between the landlord and the tenant',
      'for the flat on the second floor.',
      '',
      '1. The tenant pays the rent on the',
      'first day of each month.',
      '2. The deposit is returned within',
      'thirty days of the end of the term.',
      '3. The flat is kept clean and',
      'repairs are shared as agreed.',
    ],
    110,
    width,
    _body(styles),
  );
  // The signature lines near the foot of the sheet.
  for (final x in [_margin, size.width / 2 + 24]) {
    canvas.drawRect(
      Rect.fromLTWH(x, 500, size.width / 2 - _margin - 24, 1.5),
      Paint()..color = DoxoraPalette.neutral500,
    );
  }
}

void _invoice(Canvas canvas, Size size, DoxoraTextStyles styles) {
  final width = size.width - 2 * _margin;
  canvas.drawRect(
    Rect.fromLTWH(0, 0, size.width, 96),
    Paint()..color = DoxoraPalette.petrol700,
  );
  _text(
    canvas,
    'INVOICE',
    const Offset(_margin, 30),
    _heading(styles).copyWith(color: DoxoraPalette.neutral0),
    width: width,
  );
  _text(
    canvas,
    'No. 2026-031',
    const Offset(_margin, 112),
    _body(styles, size: 15),
    width: width,
  );
  _text(
    canvas,
    '12 March 2026',
    const Offset(_margin, 134),
    _body(styles, size: 15),
    width: width,
  );
  const rows = [
    ('Item', 'Qty', 'Price'),
    ('Scanning', '40', '120.00'),
    ('Merging', '6', '60.00'),
    ('Compressing', '12', '36.00'),
    ('Printing', '300', '1,024.00'),
  ];
  var y = 190.0;
  for (var i = 0; i < rows.length; i++) {
    final style = _body(
      styles,
      size: 14,
    ).copyWith(fontWeight: i == 0 ? DoxoraFontWeights.semibold : null);
    _text(canvas, rows[i].$1, Offset(_margin, y), style, width: 170);
    _text(canvas, rows[i].$2, Offset(_margin + 180, y), style, width: 50);
    _text(
      canvas,
      rows[i].$3,
      Offset(_margin + 240, y),
      style,
      width: 108,
      align: TextAlign.right,
    );
    canvas.drawRect(
      Rect.fromLTWH(_margin, y + 26, width, 1),
      Paint()..color = DoxoraPalette.neutral200,
    );
    y += 36;
  }
  canvas.drawRect(
    Rect.fromLTWH(size.width - _margin - 170, y + 16, 170, 44),
    Paint()..color = DoxoraPalette.marker100,
  );
  _text(
    canvas,
    'Total  1,240.00',
    Offset(size.width - _margin - 160, y + 26),
    _body(styles, size: 15).copyWith(fontWeight: DoxoraFontWeights.bold),
    width: 150,
  );
}

void _contract(Canvas canvas, Size size, DoxoraTextStyles styles) {
  final width = size.width - 2 * _margin;
  _text(
    canvas,
    'عقد إيجار',
    const Offset(_margin, 40),
    _heading(styles),
    width: width,
    rtl: true,
  );
  canvas.drawRect(
    Rect.fromLTWH(size.width - _margin - 90, 84, 90, 3),
    Paint()..color = DoxoraPalette.marker500,
  );
  _lines(
    canvas,
    const [
      'تم تحرير هذا العقد في الأول من آذار 2026',
      'بين المؤجر والمستأجر',
      'للشقة الواقعة في الطابق الثاني.',
      '',
      '1. يدفع المستأجر الإيجار في اليوم',
      'الأول من كل شهر.',
      '2. تُعاد التأمينات خلال ثلاثين يوماً',
      'من انتهاء المدة.',
      '3. تُحفظ الشقة نظيفة وتُقسَّم',
      'الإصلاحات كما اتُّفق عليه.',
    ],
    110,
    width,
    _body(styles, size: 15),
    rtl: true,
  );
  for (final x in [_margin, size.width / 2 + 24]) {
    canvas.drawRect(
      Rect.fromLTWH(x, 500, size.width / 2 - _margin - 24, 1.5),
      Paint()..color = DoxoraPalette.neutral500,
    );
  }
}

void _receipt(Canvas canvas, Size size, DoxoraTextStyles styles) {
  // A wide page with its content across the whole width: a thumbnail shows the
  // middle of it. The circle and the square are there to see a squeezed or
  // stretched picture: they stay round and square.
  canvas.drawRect(
    Rect.fromLTWH(0, 0, 70, size.height),
    Paint()..color = DoxoraPalette.petrol700,
  );
  _text(canvas, 'Receipt', const Offset(165, 36), _heading(styles), width: 300);
  canvas.drawCircle(
    Offset(size.width / 2 - 70, 230),
    60,
    Paint()..color = DoxoraPalette.petrol300,
  );
  canvas.drawRect(
    Rect.fromCenter(
      center: Offset(size.width / 2 + 70, 230),
      width: 120,
      height: 120,
    ),
    Paint()..color = DoxoraPalette.marker500,
  );
  // The lines start at x = 165 (the text hangs from the margin, 36).
  canvas.save();
  canvas.translate(129, 0);
  _lines(
    canvas,
    const ['Scanned at the desk', 'Paid in cash'],
    340,
    300,
    _body(styles),
  );
  canvas.restore();
}
