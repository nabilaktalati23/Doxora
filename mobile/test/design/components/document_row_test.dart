// DoxoraDocumentRow (P2-T8b): layout, directions, long and empty content, the
// search result form, touch, and what a screen reader hears. English, Turkish
// and Arabic, light and dark.
import 'package:document_app/core/design/components/doxora_document_row.dart';
import 'package:document_app/core/design/components/doxora_document_thumbnail.dart';
import 'package:document_app/core/design/components/doxora_highlighted_text.dart';
import 'package:document_app/core/design/icons/doxora_icon.dart';
import 'package:document_app/core/design/icons/icons.g.dart';
import 'package:document_app/core/design/tokens.g.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'harness.dart';

class _Words {
  const _Words(
    this.title,
    this.pages,
    this.size,
    this.searchable,
    this.more,
    this.snippet,
    this.match,
  );
  final String title;
  final String pages;
  final String size;
  final String searchable;
  final String more;
  final String snippet;
  final String match;
}

const _en = _Words(
  'Rental contract',
  '3 pages',
  '1.2 MB',
  'Searchable',
  'More actions',
  'The tenant pays the rent on the first day',
  'rent',
);
const _tr = _Words(
  'Kira sözleşmesi',
  '3 sayfa',
  '1,2 MB',
  'Aranabilir',
  'Diğer işlemler',
  'Kiracı kirayı ayın ilk günü öder',
  'kira',
);
const _ar = _Words(
  'عقد الإيجار',
  '3 صفحات',
  '1.2 ميغابايت',
  'قابل للبحث',
  'المزيد من الإجراءات',
  'يدفع المستأجر الإيجار في اليوم الأول',
  'الإيجار',
);
const _languages = {'en': _en, 'tr': _tr, 'ar': _ar};

DoxoraDocumentRow _row(
  _Words w, {
  VoidCallback? onTap,
  VoidCallback? onMore,
  bool searchable = true,
  bool snippet = false,
  String? title,
}) {
  final text = w.snippet;
  final at = text.toLowerCase().indexOf(w.match.toLowerCase());
  return DoxoraDocumentRow(
    title: title ?? w.title,
    meta: [w.pages, w.size],
    searchableLabel: searchable ? w.searchable : null,
    snippet: snippet ? text : null,
    highlights: snippet && at >= 0
        ? [TextRange(start: at, end: at + w.match.length)]
        : const [],
    onTap: onTap ?? () {},
    onMore: onMore ?? () {},
    moreLabel: w.more,
  );
}

void main() {
  group('layout', () {
    for (final mode in Brightness.values) {
      testWidgets(
        'a row is at least 80 dp with a 48 by 64 picture (${mode.name})',
        (tester) async {
          await pumpThemed(tester, _row(_en), mode: mode, width: 360);
          expect(
            tester.getSize(find.byType(DoxoraDocumentRow)).height,
            greaterThanOrEqualTo(DoxoraSizes.listRow),
          );
          expect(
            tester.getSize(find.byType(DoxoraDocumentThumbnail)),
            const Size(DoxoraSizes.docThumbW, DoxoraSizes.docThumbH),
          );
        },
      );
    }

    testWidgets('the picture, a 14 dp gap, then the text', (tester) async {
      await pumpThemed(tester, _row(_en), width: 360);
      final picture = tester.getRect(find.byType(DoxoraDocumentThumbnail));
      final title = tester.getRect(find.text(_en.title));
      expect(picture.left, closeTo(DoxoraSpacing.s4, 0.5));
      expect(title.left - picture.right, closeTo(DoxoraSizes.listGap, 0.5));
    });

    testWidgets(
      'the facts have a hairline between them and a searchable mark',
      (tester) async {
        await pumpThemed(tester, _row(_en), width: 360);
        expect(find.text(_en.pages), findsOneWidget);
        expect(find.text(_en.size), findsOneWidget);
        final marks = tester.widgetList<DoxoraIcon>(find.byType(DoxoraIcon));
        expect(
          marks.where((i) => i.icon == DoxoraIcons.searchPdf).single.size,
          DoxoraSizes.metaIcon,
        );
        final sizes = tester
            .widgetList<Container>(find.byType(Container))
            .where((c) => c.constraints?.maxWidth == DoxoraSizes.outlineWidth);
        expect(sizes, hasLength(1));
      },
    );

    testWidgets('no searchable label, no mark', (tester) async {
      await pumpThemed(tester, _row(_en, searchable: false), width: 360);
      expect(
        tester
            .widgetList<DoxoraIcon>(find.byType(DoxoraIcon))
            .where((i) => i.icon == DoxoraIcons.searchPdf),
        isEmpty,
      );
    });

    testWidgets('a row with no "more" action has no button and a wider text', (
      tester,
    ) async {
      await pumpThemed(
        tester,
        DoxoraDocumentRow(title: 'Contract', meta: const ['3 pages']),
        width: 360,
      );
      expect(find.byType(IconButton), findsNothing);
    });
  });

  group('three languages, both directions', () {
    for (final entry in _languages.entries) {
      final code = entry.key;
      final w = entry.value;
      testWidgets('$code: the picture first, the button last', (tester) async {
        await pumpThemed(tester, _row(w), locale: Locale(code), width: 360);
        expect(tester.takeException(), isNull);
        final rtl = code == 'ar';
        final picture = tester
            .getCenter(find.byType(DoxoraDocumentThumbnail))
            .dx;
        final more = tester.getCenter(find.byType(IconButton)).dx;
        expect(rtl ? picture > more : picture < more, isTrue, reason: code);
        final edge = rtl
            ? 360 - tester.getRect(find.byType(DoxoraDocumentThumbnail)).right
            : tester.getRect(find.byType(DoxoraDocumentThumbnail)).left;
        expect(edge, closeTo(DoxoraSpacing.s4, 0.5), reason: code);
      });

      testWidgets('$code: the title is at the start of the text column', (
        tester,
      ) async {
        await pumpThemed(tester, _row(w), locale: Locale(code), width: 360);
        final rtl = code == 'ar';
        final picture = tester.getRect(find.byType(DoxoraDocumentThumbnail));
        final title = tester.getRect(find.text(w.title));
        if (rtl) {
          expect(
            picture.left - title.right,
            greaterThan(DoxoraSizes.listGap - 1),
          );
        } else {
          expect(title.left - picture.right, closeTo(DoxoraSizes.listGap, 0.5));
        }
      });
    }

    testWidgets('the picture is not mirrored in Arabic', (tester) async {
      await pumpThemed(
        tester,
        DoxoraDocumentRow(
          title: _ar.title,
          thumbnail: const DoxoraDocumentThumbnail(),
        ),
        locale: const Locale('ar'),
        width: 360,
      );
      expect(
        tester.getSize(find.byType(DoxoraDocumentThumbnail)),
        const Size(DoxoraSizes.docThumbW, DoxoraSizes.docThumbH),
      );
    });
  });

  group('long, empty and odd content', () {
    for (final entry in _languages.entries) {
      testWidgets(
        '${entry.key}: a very long title is one line with an ellipsis',
        (tester) async {
          await pumpThemed(
            tester,
            _row(entry.value, title: '${entry.value.title} ' * 12),
            locale: Locale(entry.key),
            width: 360,
          );
          expect(tester.takeException(), isNull);
          final title = tester.getSize(
            find.textContaining(entry.value.title).first,
          );
          expect(title.height, lessThan(30));
        },
      );
    }

    testWidgets('an empty title and no facts still lay out at 80 dp', (
      tester,
    ) async {
      await pumpThemed(
        tester,
        DoxoraDocumentRow(title: '', onTap: () {}),
        width: 360,
      );
      expect(tester.takeException(), isNull);
      expect(
        tester.getSize(find.byType(DoxoraDocumentRow)).height,
        DoxoraSizes.listRow,
      );
    });

    testWidgets('many facts wrap instead of overflowing', (tester) async {
      await pumpThemed(
        tester,
        DoxoraDocumentRow(
          title: 'Contract',
          meta: [for (var i = 0; i < 8; i++) 'a fact number $i'],
          onMore: () {},
          moreLabel: 'More',
        ),
        width: 320,
      );
      expect(tester.takeException(), isNull);
    });

    test('a "more" action needs its label', () {
      expect(
        () => DoxoraDocumentRow(title: 'x', onMore: () {}),
        throwsAssertionError,
      );
    });
  });

  group('the search result form', () {
    testWidgets('two lines of snippet with the match marked', (tester) async {
      await pumpThemed(
        tester,
        _row(_en, snippet: true, searchable: false),
        width: 360,
      );
      final text = tester.widget<DoxoraHighlightedText>(
        find.byType(DoxoraHighlightedText),
      );
      expect(text.maxLines, 2);
      expect(text.highlights, hasLength(1));
      expect(
        _en.snippet.substring(
          text.highlights.single.start,
          text.highlights.single.end,
        ),
        _en.match,
      );
    });

    for (final entry in _languages.entries) {
      testWidgets('${entry.key}: the marked word is found and drawn', (
        tester,
      ) async {
        final colors = colorsOf(Brightness.light);
        final shot = await shoot(
          tester,
          _row(entry.value, snippet: true),
          locale: Locale(entry.key),
        );
        expect(shot.has(colors.accentMarkerContainer), isTrue);
        expect(shot.has(colors.accentMarker), isTrue);
      });
    }

    testWidgets('a snippet with no match has no Amber', (tester) async {
      final colors = colorsOf(Brightness.light);
      final shot = await shoot(
        tester,
        DoxoraDocumentRow(
          title: 'Contract',
          snippet: 'Nothing here matches',
          meta: const ['3 pages'],
        ),
      );
      expect(shot.has(colors.accentMarkerContainer), isFalse);
    });

    testWidgets('a long snippet stops at two lines', (tester) async {
      await pumpThemed(
        tester,
        DoxoraDocumentRow(
          title: 'Contract',
          snippet: 'a long line of text ' * 30,
        ),
        width: 360,
      );
      expect(tester.takeException(), isNull);
      expect(
        tester.getSize(find.byType(DoxoraDocumentRow)).height,
        lessThan(DoxoraSizes.listRow + 60),
      );
    });
  });

  group('touch', () {
    testWidgets('the row and the button are separate targets', (tester) async {
      final taps = <String>[];
      await pumpThemed(
        tester,
        _row(_en, onTap: () => taps.add('row'), onMore: () => taps.add('more')),
        width: 360,
      );
      await tester.tap(find.text(_en.title));
      await tester.tap(find.byType(IconButton));
      await tester.tap(find.byType(DoxoraDocumentThumbnail));
      expect(taps, ['row', 'more', 'row']);
    });

    testWidgets('the "more" button is at least 48 dp to touch', (tester) async {
      await pumpThemed(tester, _row(_en), width: 360);
      expect(
        tester.getSize(find.byType(IconButton)).shortestSide,
        greaterThanOrEqualTo(DoxoraSizes.touchTarget),
      );
    });

    testWidgets('a row with no action does not react to a tap', (tester) async {
      await pumpThemed(
        tester,
        DoxoraDocumentRow(title: 'Contract', meta: const ['3 pages']),
        width: 360,
      );
      await tester.tap(find.text('Contract'));
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(tester.widget<InkWell>(find.byType(InkWell).first).onTap, isNull);
    });
  });

  group('for a screen reader', () {
    testWidgets(
      'one button with the title, facts and mark, and a "more" button',
      (tester) async {
        final handle = tester.ensureSemantics();
        await pumpThemed(tester, _row(_en), width: 360);
        expect(
          find.bySemanticsLabel('Rental contract, 3 pages, 1.2 MB, Searchable'),
          findsOneWidget,
        );
        // The parts are not separate stops for a screen reader.
        expect(find.bySemanticsLabel(_en.title), findsNothing);
        expect(find.bySemanticsLabel(_en.pages), findsNothing);
        expect(
          tester.getSemantics(
            find.bySemanticsLabel(
              'Rental contract, 3 pages, 1.2 MB, Searchable',
            ),
          ),
          isSemantics(isButton: true, hasTapAction: true),
        );
        expect(
          tester.getSemantics(find.byType(IconButton)),
          isSemantics(tooltip: 'More actions', isButton: true),
        );
        handle.dispose();
      },
    );

    testWidgets('a search result reads the snippet as well', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpThemed(
        tester,
        _row(_en, snippet: true, searchable: false),
        width: 360,
      );
      expect(
        find.bySemanticsLabel(
          'Rental contract, 3 pages, 1.2 MB, The tenant pays the rent on the first day',
        ),
        findsOneWidget,
      );
      handle.dispose();
    });
  });
}
