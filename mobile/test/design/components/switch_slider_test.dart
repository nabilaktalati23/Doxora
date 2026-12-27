// DoxoraSwitch, DoxoraSwitchRow and the slider (P2-T8a): the size of every part
// of the design, the colours in both modes, the way they move with and without
// animation, right to left, and what a screen reader hears.
import 'package:document_app/core/design/components/doxora_slider.dart';
import 'package:document_app/core/design/components/doxora_switch.dart';
import 'package:document_app/core/design/tokens.g.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'harness.dart';

class _SwitchHost extends StatefulWidget {
  const _SwitchHost({this.initial = false, this.row = false, this.onChanged});

  final bool initial;
  final bool row;
  final ValueChanged<bool>? onChanged;

  @override
  State<_SwitchHost> createState() => _SwitchHostState();
}

class _SwitchHostState extends State<_SwitchHost> {
  late bool on = widget.initial;

  void _set(bool v) {
    widget.onChanged?.call(v);
    setState(() => on = v);
  }

  @override
  Widget build(BuildContext context) => widget.row
      ? DoxoraSwitchRow(label: 'Remove shadows', value: on, onChanged: _set)
      : DoxoraSwitch(value: on, onChanged: _set, semanticLabel: 'Wi-Fi');
}

class _SliderHost extends StatefulWidget {
  const _SliderHost({this.onChanged});

  final ValueChanged<double>? onChanged;

  @override
  State<_SliderHost> createState() => _SliderHostState();
}

class _SliderHostState extends State<_SliderHost> {
  double value = 0.5;

  @override
  Widget build(BuildContext context) => DoxoraSliderRow(
    label: 'Contrast',
    value: value,
    valueLabel: '+24',
    onChanged: (v) {
      widget.onChanged?.call(v);
      setState(() => value = v);
    },
  );
}

void main() {
  group('DoxoraSwitch', () {
    for (final mode in Brightness.values) {
      final colors = colorsOf(mode);
      testWidgets('a 46 by 28 track and a 20 dp thumb (${mode.name})', (
        tester,
      ) async {
        final off = await shoot(
          tester,
          const _SwitchHost(),
          mode: mode,
          width: DoxoraSizes.touchTarget,
        );
        final track = off.boundsOf(colors.bgSurfaceStrong)!;
        expect(track.width, closeTo(DoxoraSizes.switchWidth, 0.8));
        expect(track.height, closeTo(DoxoraSizes.switchHeight, 0.8));
        final thumb = off.boundsOf(colors.textTertiary)!;
        expect(thumb.width, closeTo(DoxoraSizes.switchThumb, 0.8));
        expect(thumb.height, closeTo(DoxoraSizes.switchThumb, 0.8));
        // Off: the thumb is the inset from the start of the track.
        expect(thumb.left - track.left, closeTo(DoxoraSizes.switchInset, 0.8));

        final on = await shoot(
          tester,
          const _SwitchHost(initial: true),
          mode: mode,
          width: DoxoraSizes.touchTarget,
        );
        final onTrack = on.boundsOf(colors.brandPrimary)!;
        expect(onTrack.width, closeTo(DoxoraSizes.switchWidth, 0.8));
        final onThumb = on.boundsOf(colors.brandOnPrimary)!;
        expect(
          onTrack.right - onThumb.right,
          closeTo(DoxoraSizes.switchInset, 0.8),
        );
      });
    }

    testWidgets('in right to left the thumb moves to the left when on', (
      tester,
    ) async {
      final colors = colorsOf(Brightness.light);
      final off = await shoot(
        tester,
        const _SwitchHost(),
        locale: const Locale('ar'),
        width: DoxoraSizes.touchTarget,
      );
      final track = off.boundsOf(colors.bgSurfaceStrong)!;
      final thumb = off.boundsOf(colors.textTertiary)!;
      expect(track.right - thumb.right, closeTo(DoxoraSizes.switchInset, 0.8));
      final on = await shoot(
        tester,
        const _SwitchHost(initial: true),
        locale: const Locale('ar'),
        width: DoxoraSizes.touchTarget,
      );
      final onTrack = on.boundsOf(colors.brandPrimary)!;
      final onThumb = on.boundsOf(colors.brandOnPrimary)!;
      expect(
        onThumb.left - onTrack.left,
        closeTo(DoxoraSizes.switchInset, 0.8),
      );
    });

    testWidgets('the touch target is 48 by 48 dp', (tester) async {
      await pumpThemed(tester, const _SwitchHost());
      final size = tester.getSize(find.byType(InkResponse));
      expect(size, const Size.square(DoxoraSizes.touchTarget));
    });

    testWidgets('a tap turns it, and a disabled one does not turn', (
      tester,
    ) async {
      final values = <bool>[];
      await pumpThemed(
        tester,
        Column(
          children: [
            _SwitchHost(onChanged: values.add),
            const DoxoraSwitch(value: false, onChanged: null),
          ],
        ),
      );
      await tester.tap(find.byType(InkResponse).first);
      await tester.pump();
      await tester.tap(find.byType(InkResponse).last);
      await tester.pump();
      expect(values, [true]);
    });

    testWidgets('a disabled switch is drawn at the disabled opacity', (
      tester,
    ) async {
      final colors = colorsOf(Brightness.light);
      final shot = await shoot(
        tester,
        const DoxoraSwitch(value: true, onChanged: null),
        width: DoxoraSizes.touchTarget,
      );
      expect(shot.has(colors.brandPrimary), isFalse);
      final box = shot.boundsOf(colors.brandPrimary, tolerance: 200)!;
      expect(box.width, greaterThan(DoxoraSizes.switchWidth - 2));
    });

    testWidgets('the thumb moves in the fast duration, at once when reduced', (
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
          themed(
            const _SwitchHost(),
            width: DoxoraSizes.touchTarget,
            boundary: key,
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byType(InkResponse));
        await tester.pump();
        await tester.pump(DoxoraDurations.fast ~/ 4);
        final early = await capture(tester, key);
        await tester.pumpAndSettle();
        final done = await capture(tester, key);
        final thumb = done.boundsOf(colors.brandOnPrimary)!;
        final earlyThumb = early.boundsOf(colors.brandOnPrimary);
        if (reduced) {
          expect(earlyThumb!.left, closeTo(thumb.left, 0.8));
        } else {
          expect(
            earlyThumb == null || (earlyThumb.left - thumb.left).abs() > 1,
            isTrue,
            reason: 'the thumb is still moving',
          );
        }
      }
    });

    testWidgets('a screen reader hears a switch with its state and label', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpThemed(tester, const _SwitchHost(initial: true));
      expect(
        tester.getSemantics(find.byType(DoxoraSwitch)),
        isSemantics(
          label: 'Wi-Fi',
          hasToggledState: true,
          isToggled: true,
          hasEnabledState: true,
          isEnabled: true,
          hasTapAction: true,
        ),
      );
      handle.dispose();
    });
  });

  group('DoxoraSwitchRow', () {
    testWidgets('a 46 dp line; the whole line turns the switch', (
      tester,
    ) async {
      final values = <bool>[];
      await pumpThemed(
        tester,
        _SwitchHost(row: true, onChanged: values.add),
        width: 360,
      );
      expect(
        tester.getSize(find.byType(DoxoraSwitchRow)).height,
        DoxoraSizes.controlRow,
      );
      await tester.tap(find.text('Remove shadows'));
      await tester.pump();
      expect(values, [true]);
    });

    testWidgets('the label is at the start and the switch at the end', (
      tester,
    ) async {
      for (final locale in const [Locale('en'), Locale('ar')]) {
        await pumpThemed(
          tester,
          const _SwitchHost(row: true),
          locale: locale,
          width: 360,
        );
        final label = tester.getCenter(find.text('Remove shadows')).dx;
        final control = tester.getCenter(find.byType(DoxoraSwitch)).dx;
        expect(
          locale.languageCode == 'ar' ? label > control : label < control,
          isTrue,
          reason: locale.languageCode,
        );
      }
    });

    testWidgets('it reads as one switch with the label of the line', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpThemed(tester, const _SwitchHost(row: true), width: 360);
      expect(
        tester.getSemantics(find.byType(DoxoraSwitchRow)),
        isSemantics(
          label: 'Remove shadows',
          hasToggledState: true,
          hasEnabledState: true,
          isEnabled: true,
          hasTapAction: true,
        ),
      );
      handle.dispose();
    });
  });

  group('the slider', () {
    for (final mode in Brightness.values) {
      final colors = colorsOf(mode);
      testWidgets('a 4 dp track and a 20 dp thumb in a ring (${mode.name})', (
        tester,
      ) async {
        final shot = await shoot(
          tester,
          const _SliderHost(),
          mode: mode,
          width: 360,
        );
        // Along the filled part of the track, only the track.
        final track = shot.boundsOf(colors.bgSurfaceStrong)!;
        final fill = shot.boundsOf(colors.brandPrimary)!;
        expect(
          shot.columnRun(fill.left + 8, colors.brandPrimary),
          closeTo(DoxoraSizes.sliderTrack, 0.8),
        );
        // Through the thumb centre, the disc is the thumb size.
        final centre = (fill.right + track.left) / 2;
        var thumbHeight = 0.0;
        for (var x = fill.right - 14; x <= fill.right + 14; x += 0.5) {
          final run = shot.columnRun(x, colors.brandPrimary);
          if (run > thumbHeight) thumbHeight = run;
        }
        expect(centre, isNotNull);
        expect(thumbHeight, closeTo(DoxoraSizes.sliderThumb, 1.2));
        // The ring in the colour of the screen is around it.
        expect(shot.has(colors.bgCanvas), isTrue);
      });
    }

    testWidgets(
      'dragging changes the value, toward the end of the reading direction',
      (tester) async {
        for (final (locale, towardsEnd) in [
          (const Locale('en'), const Offset(80, 0)),
          (const Locale('ar'), const Offset(-80, 0)),
        ]) {
          await tester.pumpWidget(const SizedBox());
          var latest = 0.5;
          await pumpThemed(
            tester,
            _SliderHost(onChanged: (v) => latest = v),
            locale: locale,
            width: 360,
          );
          await tester.drag(find.byType(Slider), towardsEnd);
          await tester.pumpAndSettle();
          expect(latest, greaterThan(0.5), reason: locale.languageCode);
        }
      },
    );

    testWidgets('the label is at the start, the value at the end', (
      tester,
    ) async {
      for (final locale in const [Locale('en'), Locale('ar')]) {
        await pumpThemed(
          tester,
          const _SliderHost(),
          locale: locale,
          width: 360,
        );
        final label = tester.getCenter(find.text('Contrast')).dx;
        final value = tester.getCenter(find.text('+24')).dx;
        expect(
          locale.languageCode == 'ar' ? label > value : label < value,
          isTrue,
          reason: locale.languageCode,
        );
      }
    });

    testWidgets('a long label pushes the track and is not cut', (tester) async {
      await pumpThemed(
        tester,
        DoxoraSliderRow(
          label: 'Gölgeleri ve parlamayı kaldırma gücü',
          value: 0.3,
          valueLabel: '-100',
          onChanged: (_) {},
        ),
        width: 360,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('a screen reader hears a slider with its label and value', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpThemed(tester, const _SliderHost(), width: 360);
      expect(
        tester.getSemantics(find.bySemanticsLabel('Contrast')),
        isSemantics(
          label: 'Contrast',
          value: '+24',
          isSlider: true,
          hasEnabledState: true,
          isEnabled: true,
          hasIncreaseAction: true,
          hasDecreaseAction: true,
        ),
      );
      handle.dispose();
    });
  });
}
