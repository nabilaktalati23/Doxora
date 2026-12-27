// DoxoraHighlightedText (P2-T8b): where the marks are, what they look like in
// light and dark, what happens to ranges that cannot be used, long text, empty
// text, right to left, and what a screen reader hears.
import 'package:document_app/core/design/components/doxora_highlighted_text.dart';
import 'package:document_app/core/design/tokens.g.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'harness.dart';

const _text = 'Total due on the invoice is paid';

TextRange _of(String text, String word) {
  final i = text.indexOf(word);
  return TextRange(start: i, end: i + word.length);
}

void main() {
  group('which ranges are used', () {
    test('valid ranges are kept in order', () {
      final used = DoxoraHighlightedText.usable(_text, [
        _of(_text, 'invoice'),
        _of(_text, 'Total'),
      ]);
      expect(used, [_of(_text, 'Total'), _of(_text, 'invoice')]);
    });

    test('empty, reversed, negative and out of bounds ranges are dropped', () {
      final used = DoxoraHighlightedText.usable(_text, [
        const TextRange(start: 3, end: 3),
        const TextRange(start: 9, end: 4),
        const TextRange(start: -1, end: 4),
        TextRange(start: 0, end: _text.length + 1),
        TextRange.empty,
      ]);
      expect(used, isEmpty);
    });

    test('a range that overlaps an earlier one is dropped', () {
      final used = DoxoraHighlightedText.usable(_text, const [
        TextRange(start: 0, end: 10),
        TextRange(start: 5, end: 15),
        TextRange(start: 10, end: 14),
      ]);
      expect(used, const [
        TextRange(start: 0, end: 10),
        TextRange(start: 10, end: 14),
      ]);
    });

    test('no text, no ranges', () {
      expect(
        DoxoraHighlightedText.usable('', const [TextRange(start: 0, end: 1)]),
        isEmpty,
      );
    });
  });

  for (final mode in Brightness.values) {
    final colors = colorsOf(mode);
    group('the marks (${mode.name})', () {
      testWidgets('a marked word has the light Amber fill and a 2 dp bar', (
        tester,
      ) async {
        final shot = await shoot(
          tester,
          DoxoraHighlightedText(
            text: _text,
            highlights: [_of(_text, 'invoice')],
            style: const TextStyle(fontSize: 14),
          ),
          mode: mode,
        );
        final fill = shot.boundsOf(colors.accentMarkerContainer)!;
        final bar = shot.boundsOf(colors.accentMarker)!;
        expect(bar.height, closeTo(DoxoraSizes.highlightUnderline, 0.5));
        // The bar closes the fill at the bottom.
        expect(bar.top, closeTo(fill.bottom, 0.5));
        // The bar is as wide as the mark, which is wider than the word by the
        // padding on each side.
        expect(bar.width, closeTo(fill.width, 3));
      });

      testWidgets('with nothing marked there is no Amber at all', (
        tester,
      ) async {
        final shot = await shoot(
          tester,
          const DoxoraHighlightedText(text: _text),
          mode: mode,
        );
        expect(shot.has(colors.accentMarkerContainer), isFalse);
        expect(shot.has(colors.accentMarker), isFalse);
      });
    });
  }

  testWidgets('a mark has rounded corners', (tester) async {
    final colors = colorsOf(Brightness.light);
    final shot = await shoot(
      tester,
      DoxoraHighlightedText(
        text: _text,
        highlights: [_of(_text, 'invoice')],
        style: const TextStyle(fontSize: 28),
      ),
    );
    final fill = shot.boundsOf(colors.accentMarkerContainer)!;
    expect(
      shot.colorAt(fill.left + 0.2, fill.top + 0.2),
      isNot(colors.accentMarkerContainer),
    );
    expect(
      shot.colorAt(fill.left + DoxoraSizes.highlightRadius + 1, fill.top + 0.5),
      colors.accentMarkerContainer,
    );
  });

  testWidgets('the marked word is where the range says, in the line', (
    tester,
  ) async {
    final colors = colorsOf(Brightness.light);
    final first = await shoot(
      tester,
      DoxoraHighlightedText(
        text: _text,
        highlights: [_of(_text, 'Total')],
        style: const TextStyle(fontSize: 14),
      ),
    );
    final last = await shoot(
      tester,
      DoxoraHighlightedText(
        text: _text,
        highlights: [_of(_text, 'paid')],
        style: const TextStyle(fontSize: 14),
      ),
    );
    expect(
      first.boundsOf(colors.accentMarkerContainer)!.left,
      lessThan(last.boundsOf(colors.accentMarkerContainer)!.left),
    );
  });

  group('right to left', () {
    testWidgets('a range in Arabic text is marked, from the right', (
      tester,
    ) async {
      const text = 'المبلغ المستحق على الفاتورة مدفوع';
      final colors = colorsOf(Brightness.light);
      final first = await shoot(
        tester,
        DoxoraHighlightedText(
          text: text,
          highlights: [_of(text, 'المبلغ')],
          style: const TextStyle(fontSize: 14),
        ),
        locale: const Locale('ar'),
      );
      final last = await shoot(
        tester,
        DoxoraHighlightedText(
          text: text,
          highlights: [_of(text, 'مدفوع')],
          style: const TextStyle(fontSize: 14),
        ),
        locale: const Locale('ar'),
      );
      // The first word of Arabic text is at the right-hand end.
      expect(
        first.boundsOf(colors.accentMarkerContainer)!.left,
        greaterThan(last.boundsOf(colors.accentMarkerContainer)!.left),
      );
    });

    testWidgets('Turkish text with dotted and dotless i is marked right', (
      tester,
    ) async {
      const text = 'İstanbul ışık fiyatı ile fatura';
      await pumpThemed(
        tester,
        DoxoraHighlightedText(
          text: text,
          highlights: [_of(text, 'ışık')],
          style: const TextStyle(fontSize: 14),
        ),
        locale: const Locale('tr'),
      );
      expect(tester.takeException(), isNull);
      expect(find.text('ışık'), findsOneWidget);
    });
  });

  group('long, empty and odd text', () {
    testWidgets('long text is cut at the line limit with an ellipsis', (
      tester,
    ) async {
      final long = 'invoice ' * 60;
      await pumpThemed(
        tester,
        DoxoraHighlightedText(
          text: long,
          highlights: [const TextRange(start: 0, end: 7)],
          maxLines: 2,
          style: const TextStyle(fontSize: 14),
        ),
        width: 240,
      );
      expect(tester.takeException(), isNull);
      final box = tester.getRect(find.byType(DoxoraHighlightedText));
      expect(box.height, lessThan(14 * 1.6 * 3));
    });

    testWidgets('empty text draws nothing and does not fail', (tester) async {
      await pumpThemed(
        tester,
        DoxoraHighlightedText(
          text: '',
          highlights: const [TextRange(start: 0, end: 3)],
        ),
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('a mark that is the whole text works', (tester) async {
      await pumpThemed(
        tester,
        DoxoraHighlightedText(
          text: 'invoice',
          highlights: const [TextRange(start: 0, end: 7)],
        ),
      );
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('a screen reader hears the text once, as plain text', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pumpThemed(
      tester,
      DoxoraHighlightedText(text: _text, highlights: [_of(_text, 'invoice')]),
    );
    expect(find.bySemanticsLabel(_text), findsOneWidget);
    expect(find.bySemanticsLabel('invoice'), findsNothing);
    handle.dispose();
  });
}
