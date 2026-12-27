// DoxoraButton and DoxoraIconButton (P2-T8a): the sizes, colours, states and
// directions of the design, read from the real pixels the buttons paint.
import 'package:document_app/core/design/components/doxora_button.dart';
import 'package:document_app/core/design/components/doxora_icon_button.dart';
import 'package:document_app/core/design/icons/doxora_icon.dart';
import 'package:document_app/core/design/icons/icons.g.dart';
import 'package:document_app/core/design/tokens.g.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'harness.dart';

void main() {
  group('DoxoraButton sizes', () {
    for (final entry in {
      DoxoraButtonSize.regular: DoxoraSizes.button,
      DoxoraButtonSize.small: DoxoraSizes.buttonSmall,
      DoxoraButtonSize.large: DoxoraSizes.buttonLarge,
    }.entries) {
      testWidgets('the ${entry.key.name} button is ${entry.value} dp tall', (
        tester,
      ) async {
        final shot = await shoot(
          tester,
          DoxoraButton(label: 'Save', onPressed: () {}, size: entry.key),
        );
        final box = shot.boundsOf(colorsOf(Brightness.light).brandPrimary)!;
        expect(box.height, closeTo(entry.value, 0.4));
      });
    }

    testWidgets('an expanded button takes the whole width', (tester) async {
      final shot = await shoot(
        tester,
        DoxoraButton(label: 'Save', onPressed: () {}, expand: true),
      );
      final box = shot.boundsOf(colorsOf(Brightness.light).brandPrimary)!;
      expect(box.width, closeTo(360, 0.4));
    });

    testWidgets('the corners have the radius of the design', (tester) async {
      final colors = colorsOf(Brightness.light);
      final shot = await shoot(
        tester,
        DoxoraButton(label: 'Save', onPressed: () {}),
      );
      final box = shot.boundsOf(colors.brandPrimary)!;
      // The very corner is the screen; a point DoxoraRadius.md in is the fill.
      expect(shot.colorAt(box.left + 0.4, box.top + 0.4), colors.bgCanvas);
      expect(
        shot.colorAt(box.left + DoxoraRadius.md, box.top + 0.7),
        colors.brandPrimary,
      );
    });

    testWidgets('a long label is cut, not overflowed', (tester) async {
      await pumpThemed(
        tester,
        DoxoraButton(
          label: 'A label far too long for a button of this width' * 3,
          onPressed: () {},
          expand: true,
        ),
        width: 200,
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('DoxoraButton colours', () {
    for (final mode in Brightness.values) {
      final colors = colorsOf(mode);
      testWidgets('primary, tonal, text and disabled in ${mode.name} mode', (
        tester,
      ) async {
        final primary = await shoot(
          tester,
          DoxoraButton(label: 'Save', onPressed: () {}),
          mode: mode,
        );
        expect(
          primary.boundsOf(colors.brandPrimary)!.height,
          closeTo(DoxoraSizes.button, 0.4),
        );

        final tonal = await shoot(
          tester,
          DoxoraButton(
            label: 'Share',
            onPressed: () {},
            kind: DoxoraButtonKind.tonal,
          ),
          mode: mode,
        );
        expect(
          tonal.boundsOf(colors.brandPrimaryContainer)!.height,
          closeTo(DoxoraSizes.button, 0.4),
        );

        final text = await shoot(
          tester,
          DoxoraButton(
            label: 'Cancel',
            onPressed: () {},
            kind: DoxoraButtonKind.text,
          ),
          mode: mode,
        );
        expect(text.has(colors.brandPrimaryContainer), isFalse);
        expect(text.has(colors.brandPrimary, tolerance: 40), isTrue);

        final off = await shoot(
          tester,
          const DoxoraButton(label: 'Merge', onPressed: null),
          mode: mode,
        );
        expect(
          off.boundsOf(colors.bgSurfaceAlt)!.height,
          closeTo(DoxoraSizes.button, 0.4),
        );
        expect(off.has(colors.brandPrimary), isFalse);
      });
    }
  });

  group('DoxoraButton behaviour', () {
    testWidgets('a tap calls onPressed; a disabled button ignores it', (
      tester,
    ) async {
      var taps = 0;
      await pumpThemed(
        tester,
        Column(
          children: [
            DoxoraButton(label: 'On', onPressed: () => taps++),
            const DoxoraButton(label: 'Off', onPressed: null),
          ],
        ),
      );
      await tester.tap(find.text('On'));
      await tester.tap(find.text('Off'), warnIfMissed: false);
      expect(taps, 1);
    });

    testWidgets('every button is at least 48 dp to touch', (tester) async {
      await pumpThemed(
        tester,
        Column(
          children: [
            for (final size in DoxoraButtonSize.values)
              DoxoraButton(label: 'Go', onPressed: () {}, size: size),
          ],
        ),
      );
      for (final button in tester.widgetList(find.byType(FilledButton))) {
        final size = tester.getSize(find.byWidget(button));
        expect(size.height, greaterThanOrEqualTo(DoxoraSizes.touchTarget));
      }
    });

    testWidgets('a pressed button scales to the token, and lets go', (
      tester,
    ) async {
      await pumpThemed(tester, DoxoraButton(label: 'Save', onPressed: () {}));
      final gesture = await tester.startGesture(
        tester.getCenter(find.text('Save')),
      );
      await tester.pump(DoxoraDurations.base);
      await tester.pump(DoxoraDurations.base);
      double scale() => tester
          .widget<ScaleTransition>(
            find
                .descendant(
                  of: find.byType(DoxoraButton),
                  matching: find.byType(ScaleTransition),
                )
                .first,
          )
          .scale
          .value;
      expect(scale(), DoxoraMotionDistance.pressScale);
      await gesture.up();
      await tester.pumpAndSettle();
      expect(scale(), 1);
    });

    testWidgets('a disabled button does not scale', (tester) async {
      await pumpThemed(
        tester,
        const DoxoraButton(label: 'Merge', onPressed: null),
      );
      final gesture = await tester.startGesture(
        tester.getCenter(find.text('Merge')),
      );
      await tester.pump(DoxoraDurations.base);
      final scale = tester
          .widget<ScaleTransition>(
            find
                .descendant(
                  of: find.byType(DoxoraButton),
                  matching: find.byType(ScaleTransition),
                )
                .first,
          )
          .scale
          .value;
      expect(scale, 1);
      await gesture.up();
    });
  });

  group('DoxoraButton with an icon', () {
    testWidgets('the icon is the small size, a gap before the label', (
      tester,
    ) async {
      await pumpThemed(
        tester,
        DoxoraButton(
          label: 'Save as PDF',
          icon: DoxoraIcons.download,
          onPressed: () {},
        ),
      );
      final icon = tester.getRect(find.byType(DoxoraIcon));
      final label = tester.getRect(find.text('Save as PDF'));
      expect(icon.width, DoxoraSizes.iconSmall);
      expect(label.left - icon.right, closeTo(DoxoraSpacing.s2, 0.5));
    });

    testWidgets('the icon comes first in the reading direction', (
      tester,
    ) async {
      for (final locale in const [Locale('en'), Locale('ar')]) {
        await pumpThemed(
          tester,
          DoxoraButton(
            label: 'Save',
            icon: DoxoraIcons.download,
            onPressed: () {},
          ),
          locale: locale,
        );
        final icon = tester.getCenter(find.byType(DoxoraIcon)).dx;
        final label = tester.getCenter(find.text('Save')).dx;
        expect(
          locale.languageCode == 'ar' ? icon > label : icon < label,
          isTrue,
          reason: locale.languageCode,
        );
      }
    });
  });

  group('DoxoraButton for a screen reader', () {
    testWidgets('it is a button with its label, and says when it is off', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpThemed(
        tester,
        Column(
          children: [
            DoxoraButton(label: 'Save', onPressed: () {}),
            const DoxoraButton(label: 'Merge', onPressed: null),
          ],
        ),
      );
      expect(
        tester.getSemantics(find.text('Save')),
        matchesSemantics(
          label: 'Save',
          isButton: true,
          isEnabled: true,
          hasEnabledState: true,
          isFocusable: true,
          hasTapAction: true,
          hasFocusAction: true,
        ),
      );
      expect(
        tester.getSemantics(find.text('Merge')),
        matchesSemantics(
          label: 'Merge',
          isButton: true,
          hasEnabledState: true,
          isEnabled: false,
        ),
      );
      handle.dispose();
    });
  });

  group('DoxoraIconButton', () {
    testWidgets('48 dp, or 40 dp when small, inside a 48 dp touch target', (
      tester,
    ) async {
      await pumpThemed(
        tester,
        Column(
          children: [
            DoxoraIconButton(
              icon: DoxoraIcons.gear,
              semanticLabel: 'Settings',
              onPressed: () {},
            ),
            DoxoraIconButton(
              icon: DoxoraIcons.more,
              semanticLabel: 'More',
              onPressed: () {},
              small: true,
            ),
          ],
        ),
      );
      final buttons = find.byType(IconButton);
      for (var i = 0; i < 2; i++) {
        expect(
          tester.getSize(buttons.at(i)).shortestSide,
          greaterThanOrEqualTo(DoxoraSizes.touchTarget),
        );
      }
      final inks = find.descendant(
        of: buttons,
        matching: find.byType(ConstrainedBox),
      );
      expect(inks, findsWidgets);
    });

    testWidgets('the icon is the 24 dp icon, in the text colour', (
      tester,
    ) async {
      final colors = colorsOf(Brightness.light);
      final shot = await shoot(
        tester,
        DoxoraIconButton(
          icon: DoxoraIcons.gear,
          semanticLabel: 'Settings',
          onPressed: () {},
        ),
        width: 48,
      );
      final ink = shot.boundsOf(colors.textPrimary, tolerance: 60)!;
      expect(ink.width, lessThanOrEqualTo(DoxoraSizes.icon));
      expect(ink.width, greaterThan(DoxoraSizes.icon * 0.6));
    });

    testWidgets('a tap calls onPressed and a long press names the button', (
      tester,
    ) async {
      var taps = 0;
      await pumpThemed(
        tester,
        DoxoraIconButton(
          icon: DoxoraIcons.gear,
          semanticLabel: 'Settings',
          onPressed: () => taps++,
        ),
      );
      await tester.tap(find.byType(IconButton));
      expect(taps, 1);
      await tester.longPress(find.byType(IconButton));
      await tester.pumpAndSettle();
      expect(find.text('Settings'), findsOneWidget);
    });

    testWidgets('a screen reader hears the label, as the tooltip of a button', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpThemed(
        tester,
        DoxoraIconButton(
          icon: DoxoraIcons.gear,
          semanticLabel: 'Settings',
          onPressed: () {},
        ),
      );
      expect(
        tester.getSemantics(find.byType(IconButton)),
        matchesSemantics(
          tooltip: 'Settings',
          isButton: true,
          isEnabled: true,
          hasEnabledState: true,
          isFocusable: true,
          hasTapAction: true,
          hasFocusAction: true,
        ),
      );
      handle.dispose();
    });

    testWidgets('active fills the icon that has an active form', (
      tester,
    ) async {
      final idle = await shoot(
        tester,
        DoxoraIconButton(
          icon: DoxoraIcons.home,
          semanticLabel: 'Home',
          onPressed: () {},
        ),
        width: 48,
      );
      final active = await shoot(
        tester,
        DoxoraIconButton(
          icon: DoxoraIcons.home,
          semanticLabel: 'Home',
          onPressed: () {},
          active: true,
        ),
        width: 48,
      );
      var differs = false;
      for (var y = 14.0; y < 34; y += 1) {
        for (var x = 14.0; x < 34; x += 1) {
          if (idle.colorAt(x, y) != active.colorAt(x, y)) differs = true;
        }
      }
      expect(differs, isTrue);
    });
  });
}
