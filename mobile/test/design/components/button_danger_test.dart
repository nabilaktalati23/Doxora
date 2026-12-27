// The danger kind and autofocus of DoxoraButton (P2-T8c): the red button of a
// permanent delete, and the safe first focus of a dialog.
import 'package:document_app/core/design/components/doxora_button.dart';
import 'package:document_app/core/design/tokens.g.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'harness.dart';
import 'overlay_harness.dart';

Widget _danger({VoidCallback? onPressed}) => DoxoraButton(
  label: 'Delete',
  kind: DoxoraButtonKind.danger,
  onPressed: onPressed,
);

void main() {
  for (final mode in Brightness.values) {
    final colors = colorsOf(mode);
    group('the danger button (${mode.name})', () {
      testWidgets('is filled with the error colour, 48 dp tall', (
        tester,
      ) async {
        final shot = await shoot(tester, _danger(onPressed: () {}), mode: mode);
        final box = shot.boundsOf(colors.errorSolid)!;
        expect(box.height, closeTo(DoxoraSizes.button, 0.4));
        // The label is in the colour made for the error fill.
        expect(shot.has(colors.errorOnSolid, tolerance: 40), isTrue);
      });

      testWidgets('disabled is quiet, not red', (tester) async {
        final shot = await shoot(tester, _danger(), mode: mode);
        expect(shot.has(colors.errorSolid), isFalse);
        expect(shot.has(colors.bgSurfaceAlt), isTrue);
      });

      test('its text is readable on the red (4.5 or more)', () {
        expect(
          contrast(colors.errorSolid, colors.errorOnSolid),
          greaterThanOrEqualTo(4.5),
        );
      });
    });
  }

  testWidgets('a tap calls onPressed; it scales like the other buttons', (
    tester,
  ) async {
    var taps = 0;
    await pumpThemed(tester, _danger(onPressed: () => taps++));
    await tester.tap(find.text('Delete'));
    await tester.pump();
    expect(taps, 1);
    final gesture = await tester.startGesture(
      tester.getCenter(find.text('Delete')),
    );
    await tester.pump(const Duration(milliseconds: 300));
    final scale = tester
        .widget<AnimatedScale>(
          find
              .ancestor(
                of: find.byType(FilledButton),
                matching: find.byType(AnimatedScale),
              )
              .first,
        )
        .scale;
    expect(scale, DoxoraMotionDistance.pressScale);
    await gesture.up();
  });

  group('autofocus', () {
    testWidgets('takes the focus when asked', (tester) async {
      await pumpThemed(
        tester,
        DoxoraButton(
          label: 'Cancel',
          kind: DoxoraButtonKind.text,
          autofocus: true,
          onPressed: () {},
        ),
      );
      await tester.pump();
      expect(
        Focus.of(tester.element(find.text('Cancel'))).hasPrimaryFocus,
        isTrue,
      );
    });

    testWidgets('does not take it by default', (tester) async {
      await pumpThemed(tester, DoxoraButton(label: 'Cancel', onPressed: () {}));
      await tester.pump();
      expect(
        Focus.of(tester.element(find.text('Cancel'))).hasPrimaryFocus,
        isFalse,
      );
    });
  });
}
