// DoxoraChip and DoxoraSegmentedControl (P2-T8a): sizes, colours, the change
// of state with and without motion, right to left, and what a screen reader
// hears.
import 'package:document_app/core/design/components/doxora_chip.dart';
import 'package:document_app/core/design/components/doxora_segmented_control.dart';
import 'package:document_app/core/design/icons/doxora_icon.dart';
import 'package:document_app/core/design/tokens.g.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'harness.dart';

/// A chip that keeps its own state, as a screen would.
class _ChipHost extends StatefulWidget {
  const _ChipHost({this.initial = false, this.onChanged});

  final bool initial;
  final ValueChanged<bool>? onChanged;

  @override
  State<_ChipHost> createState() => _ChipHostState();
}

class _ChipHostState extends State<_ChipHost> {
  late bool on = widget.initial;

  @override
  Widget build(BuildContext context) => DoxoraChip(
    label: 'PDF',
    selected: on,
    onSelected: (v) {
      widget.onChanged?.call(v);
      setState(() => on = v);
    },
  );
}

const _segments = [
  DoxoraSegment(value: 0, label: 'Light'),
  DoxoraSegment(value: 1, label: 'Balanced'),
  DoxoraSegment(value: 2, label: 'Strong'),
];

class _SegmentHost extends StatefulWidget {
  const _SegmentHost({this.onChanged});

  final ValueChanged<int>? onChanged;

  @override
  State<_SegmentHost> createState() => _SegmentHostState();
}

class _SegmentHostState extends State<_SegmentHost> {
  int value = 1;

  @override
  Widget build(BuildContext context) => DoxoraSegmentedControl<int>(
    segments: _segments,
    selected: value,
    onChanged: (v) {
      widget.onChanged?.call(v);
      setState(() => value = v);
    },
  );
}

void main() {
  group('DoxoraChip', () {
    for (final mode in Brightness.values) {
      final colors = colorsOf(mode);
      testWidgets(
        '36 dp tall; off is an outline, on is light Petrol (${mode.name})',
        (tester) async {
          final off = await shoot(
            tester,
            DoxoraChip(label: 'PDF', selected: false, onSelected: (_) {}),
            mode: mode,
          );
          // Off: no fill, the outline of the design on the left edge.
          expect(off.has(colors.brandPrimaryContainer), isFalse);
          expect(
            off.boundsOf(colors.borderStrong)!.height,
            closeTo(DoxoraSizes.chip, 0.7),
          );
          expect(off.dpHeight, closeTo(DoxoraSizes.touchTarget, 0.4));

          final on = await shoot(
            tester,
            DoxoraChip(label: 'PDF', selected: true, onSelected: (_) {}),
            mode: mode,
          );
          final box = on.boundsOf(colors.brandPrimaryContainer)!;
          expect(box.height, closeTo(DoxoraSizes.chip, 0.4));
          expect(on.has(colors.borderStrong), isFalse);
        },
      );
    }

    testWidgets('the corners have the small radius', (tester) async {
      final colors = colorsOf(Brightness.light);
      final shot = await shoot(
        tester,
        DoxoraChip(label: 'PDF', selected: true, onSelected: (_) {}),
      );
      final box = shot.boundsOf(colors.brandPrimaryContainer)!;
      expect(shot.colorAt(box.left + 0.4, box.top + 0.4), colors.bgCanvas);
      expect(
        shot.colorAt(box.left + DoxoraRadius.sm, box.top + 0.7),
        colors.brandPrimaryContainer,
      );
    });

    testWidgets('a check appears when it is on, before the label', (
      tester,
    ) async {
      await pumpThemed(tester, const _ChipHost());
      expect(find.byType(DoxoraIcon), findsNothing);
      await tester.tap(find.text('PDF'));
      await tester.pumpAndSettle();
      final icon = tester.getRect(find.byType(DoxoraIcon));
      final label = tester.getRect(find.text('PDF'));
      expect(icon.width, DoxoraSizes.chipIcon);
      expect(label.left - icon.right, closeTo(DoxoraSizes.chipGap, 0.5));
    });

    testWidgets('in right to left the check is on the right of the label', (
      tester,
    ) async {
      await pumpThemed(
        tester,
        const _ChipHost(initial: true),
        locale: const Locale('ar'),
      );
      expect(
        tester.getCenter(find.byType(DoxoraIcon)).dx,
        greaterThan(tester.getCenter(find.text('PDF')).dx),
      );
    });

    testWidgets('a tap reports the new value, and a disabled chip stays', (
      tester,
    ) async {
      final values = <bool>[];
      await pumpThemed(
        tester,
        Column(
          children: [
            _ChipHost(onChanged: values.add),
            const DoxoraChip(label: 'Off', selected: false, onSelected: null),
          ],
        ),
      );
      await tester.tap(find.text('PDF'));
      await tester.pump();
      await tester.tap(find.text('PDF'));
      await tester.pump();
      await tester.tap(find.text('Off'));
      await tester.pump();
      expect(values, [true, false]);
    });

    testWidgets('the change takes the fast duration, and none when reduced', (
      tester,
    ) async {
      final colors = colorsOf(Brightness.light);
      for (final reduced in [false, true]) {
        await tester.pumpWidget(const SizedBox());
        final key = GlobalKey();
        tester.platformDispatcher.accessibilityFeaturesTestValue =
            FakeAccessibilityFeatures(disableAnimations: reduced);
        addTearDown(
          tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
        );
        await tester.pumpWidget(
          themed(const _ChipHost(), width: 360, boundary: key),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('PDF'));
        await tester.pump();
        // The first frame of the change.
        final first = (await capture(tester, key)).colorAt(10, 24);
        await tester.pumpAndSettle();
        final last = (await capture(tester, key)).colorAt(10, 24);
        expect(last, colors.brandPrimaryContainer);
        if (reduced) {
          expect(first, last, reason: 'reduced motion is immediate');
        } else {
          expect(first, isNot(last), reason: 'the fill is still arriving');
        }
      }
    });

    testWidgets('a screen reader hears a button that is selected or not', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpThemed(tester, const _ChipHost(initial: true));
      expect(
        tester.getSemantics(find.text('PDF')),
        isSemantics(label: 'PDF', isButton: true, isSelected: true),
      );
      handle.dispose();
    });
  });

  group('DoxoraSegmentedControl', () {
    for (final mode in Brightness.values) {
      final colors = colorsOf(mode);
      testWidgets(
        'a 44 dp track with the chosen segment lifted (${mode.name})',
        (tester) async {
          final shot = await shoot(tester, const _SegmentHost(), mode: mode);
          final track = shot.boundsOf(colors.bgSurfaceAlt)!;
          expect(
            track.height,
            closeTo(
              DoxoraSizes.segmentedItem + 2 * DoxoraSizes.segmentedPadding,
              0.8,
            ),
          );
          final lifted = mode == Brightness.dark
              ? colors.bgSurfaceStrong
              : colors.bgSurface;
          final chosen = shot.boundsOf(lifted)!;
          expect(chosen.height, closeTo(DoxoraSizes.segmentedItem, 0.8));
          // Three equal segments: the chosen one is a third of the inner width.
          expect(
            chosen.width,
            closeTo((360 - 2 * DoxoraSizes.segmentedPadding) / 3, 1.2),
          );
        },
      );
    }

    testWidgets('a tap on another segment chooses it', (tester) async {
      final values = <int>[];
      await pumpThemed(tester, _SegmentHost(onChanged: values.add), width: 360);
      await tester.tap(find.text('Strong'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Light'));
      await tester.pumpAndSettle();
      expect(values, [2, 0]);
    });

    testWidgets('the first choice is at the start of the reading direction', (
      tester,
    ) async {
      for (final locale in const [Locale('en'), Locale('ar')]) {
        await pumpThemed(
          tester,
          const _SegmentHost(),
          locale: locale,
          width: 360,
        );
        final first = tester.getCenter(find.text('Light')).dx;
        final last = tester.getCenter(find.text('Strong')).dx;
        expect(
          locale.languageCode == 'ar' ? first > last : first < last,
          isTrue,
          reason: locale.languageCode,
        );
      }
    });

    testWidgets('exactly one segment is selected for a screen reader', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpThemed(tester, const _SegmentHost(), width: 360);
      for (final (label, on) in [
        ('Light', false),
        ('Balanced', true),
        ('Strong', false),
      ]) {
        expect(
          tester.getSemantics(find.text(label)),
          isSemantics(label: label, isButton: true, isSelected: on),
          reason: label,
        );
      }
      handle.dispose();
    });

    testWidgets('two choices is the least; fewer is refused', (tester) async {
      expect(
        () => DoxoraSegmentedControl<int>(
          segments: const [DoxoraSegment(value: 0, label: 'Only')],
          selected: 0,
          onChanged: (_) {},
        ),
        throwsAssertionError,
      );
    });
  });

  // Twice the text size, in Arabic (whose lines are taller): the letters lost
  // their lower half, because the box kept its height.
  group('large text is not cut off', () {
    for (final (name, child, floor) in [
      (
        'chip',
        DoxoraChip(label: 'صور', selected: true, onSelected: (_) {}),
        DoxoraSizes.chip,
      ),
      (
        'segmented control',
        DoxoraSegmentedControl<int>(
          segments: const [
            DoxoraSegment(value: 0, label: 'الأصلي'),
            DoxoraSegment(value: 1, label: 'منظّم'),
          ],
          selected: 0,
          onChanged: (_) {},
        ),
        DoxoraSizes.segmentedItem,
      ),
    ]) {
      testWidgets(name, (tester) async {
        for (final scale in [1.0, 2.0]) {
          await tester.pumpWidget(
            themed(
              MediaQuery(
                data: MediaQueryData(textScaler: TextScaler.linear(scale)),
                child: child,
              ),
              locale: const Locale('ar'),
            ),
          );
          await tester.pumpAndSettle();
          final box = tester.getSize(find.byType(AnimatedContainer).first);
          final text = tester.renderObject<RenderParagraph>(
            find.byType(RichText).first,
          );
          final needed = text.getMaxIntrinsicHeight(double.infinity);
          expect(text.size.height, needed, reason: 'text at $scale');
          expect(box.height, greaterThanOrEqualTo(needed));
          if (scale == 1) expect(box.height, floor);
        }
      });
    }
  });
}
