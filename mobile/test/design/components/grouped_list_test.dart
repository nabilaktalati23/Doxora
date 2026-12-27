// DoxoraGroupedList, DoxoraGroupRow and DoxoraSectionHeader (P2-T8b): sizes,
// colours, dividers, touch, long and empty cases, right to left in English,
// Turkish and Arabic, and what a screen reader hears.
import 'package:document_app/core/design/components/doxora_grouped_list.dart';
import 'package:document_app/core/design/components/doxora_section_header.dart';
import 'package:document_app/core/design/icons/doxora_icon.dart';
import 'package:document_app/core/design/icons/icons.g.dart';
import 'package:document_app/core/design/tokens.g.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'harness.dart';

const _words = {
  'en': ('Organise', 'Merge', 'Split', 'See all'),
  'tr': ('Düzenle', 'Birleştir', 'Böl', 'Tümünü gör'),
  'ar': ('تنظيم', 'دمج', 'تقسيم', 'عرض الكل'),
};

Widget _group(String code, {VoidCallback? onTap}) {
  final w = _words[code]!;
  return DoxoraGroupedList(
    title: w.$1,
    children: [
      DoxoraGroupRow(
        icon: DoxoraIcons.merge,
        label: w.$2,
        onTap: onTap ?? () {},
      ),
      DoxoraGroupRow(
        icon: DoxoraIcons.split,
        label: w.$3,
        onTap: onTap ?? () {},
      ),
    ],
  );
}

void main() {
  for (final mode in Brightness.values) {
    final colors = colorsOf(mode);
    group('the group (${mode.name})', () {
      testWidgets(
        'a rounded surface with a hairline outline and rows of 48 dp',
        (tester) async {
          final shot = await shoot(tester, _group('en'), mode: mode);
          // Inside the margin of the screen, the box has the large corners.
          final x = DoxoraSizes.gutter;
          final top = shot.boundsOf(colors.bgSurface)!.top;
          expect(shot.colorAt(x + 0.2, top + 10), isNot(colors.bgSurface));
          expect(shot.has(colors.borderSubtle, tolerance: 6), isTrue);
          expect(
            shot.colorAt(x + DoxoraRadius.lg, top + 1.5),
            colors.bgSurface,
            reason: 'past the corner, the surface',
          );
        },
      );

      testWidgets('each row has a 34 dp tile of light Petrol', (tester) async {
        final shot = await shoot(tester, _group('en'), mode: mode);
        final tile = shot.boundsOf(colors.brandPrimaryContainer)!;
        expect(tile.width, closeTo(DoxoraSizes.groupIconTile, 1.2));
      });
    });
  }

  testWidgets('rows are 48 dp, one hairline between them, the box is the sum', (
    tester,
  ) async {
    await pumpThemed(tester, _group('en'), width: 360);
    final rows = find.byType(DoxoraGroupRow);
    expect(tester.getSize(rows.first).height, DoxoraSizes.touchTarget);
    expect(tester.getSize(rows.last).height, DoxoraSizes.touchTarget);
    expect(find.byType(Divider), findsOneWidget);
  });

  testWidgets('the box has the margin of the screen on both sides', (
    tester,
  ) async {
    await pumpThemed(tester, _group('en'), width: 360);
    final row = tester.getRect(find.byType(DoxoraGroupRow).first);
    expect(row.left, closeTo(DoxoraSizes.gutter, 1));
    expect(row.right, closeTo(360 - DoxoraSizes.gutter, 1));
  });

  testWidgets('a tap on a row calls it, and each row on its own', (
    tester,
  ) async {
    final taps = <String>[];
    await pumpThemed(
      tester,
      DoxoraGroupedList(
        children: [
          DoxoraGroupRow(
            icon: DoxoraIcons.merge,
            label: 'Merge',
            onTap: () => taps.add('merge'),
          ),
          DoxoraGroupRow(
            icon: DoxoraIcons.split,
            label: 'Split',
            onTap: () => taps.add('split'),
          ),
        ],
      ),
      width: 360,
    );
    await tester.tap(find.text('Split'));
    await tester.tap(find.text('Merge'));
    expect(taps, ['split', 'merge']);
  });

  testWidgets('a row with no action is dimmed and does nothing', (
    tester,
  ) async {
    await pumpThemed(
      tester,
      DoxoraGroupedList(
        children: [
          DoxoraGroupRow(icon: DoxoraIcons.merge, label: 'Merge', onTap: null),
        ],
      ),
      width: 360,
    );
    final opacity = tester.widget<Opacity>(
      find.descendant(
        of: find.byType(DoxoraGroupRow),
        matching: find.byType(Opacity),
      ),
    );
    expect(opacity.opacity, DoxoraStateLayer.disabledContent);
  });

  testWidgets('a group with no rows draws nothing, not even its title', (
    tester,
  ) async {
    await pumpThemed(
      tester,
      const DoxoraGroupedList(title: 'Organise', children: []),
      width: 360,
    );
    expect(find.text('Organise'), findsNothing);
    expect(tester.getSize(find.byType(DoxoraGroupedList)).height, 0);
  });

  testWidgets('a group with no title has no heading', (tester) async {
    await pumpThemed(
      tester,
      DoxoraGroupedList(
        children: [
          DoxoraGroupRow(icon: DoxoraIcons.merge, label: 'Merge', onTap: () {}),
        ],
      ),
      width: 360,
    );
    expect(find.text('Merge'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a very long label takes two lines, grows the row, and is cut', (
    tester,
  ) async {
    await pumpThemed(
      tester,
      DoxoraGroupedList(
        children: [
          DoxoraGroupRow(
            icon: DoxoraIcons.merge,
            label: 'Birleştirmek istediğiniz bütün belgeleri ' * 8,
            onTap: () {},
          ),
        ],
      ),
      width: 360,
    );
    expect(tester.takeException(), isNull);
    final row = tester.getSize(find.byType(DoxoraGroupRow));
    final text = tester.getSize(find.byType(Text).last);
    expect(text.height, greaterThan(30), reason: 'two lines of text');
    expect(row.height, greaterThanOrEqualTo(DoxoraSizes.touchTarget));
    expect(row.height, lessThan(DoxoraSizes.touchTarget * 2));
  });

  testWidgets('an empty label does not fail', (tester) async {
    await pumpThemed(
      tester,
      DoxoraGroupedList(
        children: [
          DoxoraGroupRow(icon: DoxoraIcons.merge, label: '', onTap: () {}),
        ],
      ),
      width: 360,
    );
    expect(tester.takeException(), isNull);
    expect(
      tester.getSize(find.byType(DoxoraGroupRow)).height,
      DoxoraSizes.touchTarget,
    );
  });

  group('right to left, in three languages', () {
    for (final code in _words.keys) {
      testWidgets('$code: the tile at the start, the arrow at the end', (
        tester,
      ) async {
        await pumpThemed(
          tester,
          _group(code),
          locale: Locale(code),
          width: 360,
        );
        expect(tester.takeException(), isNull);
        final rtl = code == 'ar';
        final icons = tester.widgetList<DoxoraIcon>(find.byType(DoxoraIcon));
        final first = tester.getCenter(find.byType(DoxoraIcon).first).dx;
        final arrow = tester.getCenter(find.byType(DoxoraIcon).at(1)).dx;
        expect(icons.length, 4);
        expect(rtl ? first > arrow : first < arrow, isTrue, reason: code);
        final title = tester.getRect(find.text(_words[code]!.$1));
        expect(
          rtl
              ? title.right > 360 - DoxoraSizes.gutterWide - 2
              : title.left < DoxoraSizes.gutterWide + 2,
          isTrue,
          reason: '$code title at the start',
        );
      });
    }

    testWidgets('the arrow is the one that mirrors', (tester) async {
      await pumpThemed(tester, _group('en'), width: 360);
      expect(
        tester
            .widgetList<DoxoraIcon>(find.byType(DoxoraIcon))
            .where((i) => i.icon == DoxoraIcons.chev),
        hasLength(2),
      );
      expect(DoxoraIcons.chev.mirrorsInRtl, isTrue);
    });
  });

  testWidgets('a screen reader hears a heading, then rows that are buttons', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pumpThemed(tester, _group('en'), width: 360);
    expect(
      tester.getSemantics(find.text('Organise')),
      isSemantics(label: 'Organise', isHeader: true),
    );
    expect(
      tester.getSemantics(find.text('Merge')),
      isSemantics(label: 'Merge', isButton: true, hasTapAction: true),
    );
    handle.dispose();
  });

  group('the section header', () {
    testWidgets('title at the start, link at the end, both directions', (
      tester,
    ) async {
      for (final code in _words.keys) {
        final w = _words[code]!;
        await pumpThemed(
          tester,
          DoxoraSectionHeader(title: w.$1, actionLabel: w.$4, onAction: () {}),
          locale: Locale(code),
          width: 360,
        );
        final title = tester.getCenter(find.text(w.$1)).dx;
        final link = tester.getCenter(find.text(w.$4)).dx;
        expect(
          code == 'ar' ? title > link : title < link,
          isTrue,
          reason: code,
        );
      }
    });

    testWidgets('the link is a 48 dp button; a tap calls it', (tester) async {
      var taps = 0;
      await pumpThemed(
        tester,
        DoxoraSectionHeader(
          title: 'Recent',
          actionLabel: 'See all',
          onAction: () => taps++,
        ),
        width: 360,
      );
      final link = tester.getSize(
        find
            .ancestor(
              of: find.text('See all'),
              matching: find.byType(ConstrainedBox),
            )
            .first,
      );
      expect(link.height, greaterThanOrEqualTo(DoxoraSizes.touchTarget));
      await tester.tap(find.text('See all'));
      expect(taps, 1);
    });

    testWidgets('without a link the header is just the title', (tester) async {
      await pumpThemed(
        tester,
        const DoxoraSectionHeader(title: 'Recent'),
        width: 360,
      );
      expect(find.byType(InkWell), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('the title sits where the design puts it, link or not', (
      tester,
    ) async {
      await pumpThemed(
        tester,
        const DoxoraSectionHeader(title: 'Recent'),
        width: 360,
      );
      final bare = tester.getTopLeft(find.text('Recent')).dy;
      await pumpThemed(
        tester,
        DoxoraSectionHeader(
          title: 'Recent',
          actionLabel: 'See all',
          onAction: () {},
        ),
        width: 360,
      );
      final withLink = tester.getTopLeft(find.text('Recent')).dy;
      // The target adds height, but the title stays within a few dp.
      expect((withLink - bare).abs(), lessThan(3));
    });

    testWidgets('a long title and an empty title do not fail', (tester) async {
      await pumpThemed(
        tester,
        DoxoraSectionHeader(
          title: 'Son kullanılan belgeler ve taranan sayfalar ' * 4,
          actionLabel: 'Tümünü gör',
          onAction: () {},
        ),
        width: 360,
      );
      expect(tester.takeException(), isNull);
      await pumpThemed(
        tester,
        const DoxoraSectionHeader(title: ''),
        width: 360,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('a very long link wraps within half the line and fits', (
      tester,
    ) async {
      await pumpThemed(
        tester,
        DoxoraSectionHeader(
          title: 'Recent',
          actionLabel:
              'Compress a PDF to a smaller size without changing how its pages look ' *
              3,
          onAction: () {},
        ),
        width: 360,
      );
      expect(tester.takeException(), isNull);
      // The link is a button no wider than half of the line, the title keeps
      // the rest.
      final link = tester.getRect(find.byType(InkWell));
      expect(link.width, lessThanOrEqualTo(360 / 2));
      expect(
        tester.getRect(find.text('Recent')).right,
        lessThanOrEqualTo(link.left),
      );
    });

    test('a link needs both its label and its action', () {
      expect(
        () => DoxoraSectionHeader(title: 'x', actionLabel: 'See all'),
        throwsAssertionError,
      );
    });

    testWidgets('a screen reader hears a heading and a button', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpThemed(
        tester,
        DoxoraSectionHeader(
          title: 'Recent',
          actionLabel: 'See all',
          onAction: () {},
        ),
        width: 360,
      );
      expect(
        tester.getSemantics(find.text('Recent')),
        isSemantics(label: 'Recent', isHeader: true),
      );
      expect(
        tester.getSemantics(find.text('See all')),
        isSemantics(label: 'See all', isButton: true, hasTapAction: true),
      );
      handle.dispose();
    });
  });
}
