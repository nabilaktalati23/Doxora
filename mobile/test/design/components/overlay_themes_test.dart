// The Material themes of the overlays (P2-T8c): a plain Material snackbar,
// dialog, bottom sheet or progress bar already has the look of Doxora, in both
// themes and for the Arabic scale, and the existing theme is otherwise intact.
import 'package:document_app/core/design/tokens.g.dart';
import 'package:document_app/core/design/theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'harness.dart';

void main() {
  for (final mode in Brightness.values) {
    for (final locale in const [Locale('en'), Locale('ar')]) {
      final colors = colorsOf(mode);
      final theme = mode == Brightness.dark
          ? DoxoraTheme.dark(locale)
          : DoxoraTheme.light(locale);
      group('${mode.name}, ${locale.languageCode}', () {
        test('the snackbar floats in deep Petrol with the amber action', () {
          final s = theme.snackBarTheme;
          expect(s.behavior, SnackBarBehavior.floating);
          expect(s.backgroundColor, DoxoraPalette.petrol900);
          expect(s.actionTextColor, colors.accentMarker);
          expect(s.contentTextStyle!.color, colors.brandOnHero);
          expect(s.insetPadding, const EdgeInsets.all(DoxoraSizes.gutter));
          expect(
            (s.shape! as RoundedRectangleBorder).borderRadius,
            BorderRadius.circular(DoxoraRadius.md),
          );
        });

        test(
          'the dialog is the surface, 20 dp, over the scrim, 360 dp at most',
          () {
            final d = theme.dialogTheme;
            expect(d.backgroundColor, colors.bgSurface);
            expect(d.barrierColor, colors.overlayScrim);
            expect(d.constraints!.maxWidth, DoxoraSizes.overlayMaxWidth);
            expect(
              (d.shape! as RoundedRectangleBorder).borderRadius,
              BorderRadius.circular(DoxoraRadius.lg),
            );
            expect(d.titleTextStyle!.color, colors.textPrimary);
            expect(d.contentTextStyle!.color, colors.textSecondary);
          },
        );

        test('the bottom sheet is the surface with 28 dp top corners', () {
          final b = theme.bottomSheetTheme;
          expect(b.backgroundColor, colors.bgSurface);
          expect(b.modalBackgroundColor, colors.bgSurface);
          expect(b.modalBarrierColor, colors.overlayScrim);
          expect(
            (b.shape! as RoundedRectangleBorder).borderRadius,
            const BorderRadius.vertical(top: Radius.circular(DoxoraRadius.xl)),
          );
          expect(b.showDragHandle, isFalse);
        });

        test('the progress bar is Petrol on the strong track, 6 dp', () {
          final p = theme.progressIndicatorTheme;
          expect(p.color, colors.brandPrimary);
          expect(p.linearTrackColor, colors.bgSurfaceStrong);
          expect(p.linearMinHeight, DoxoraSizes.progressTrack);
        });
      });
    }
  }

  testWidgets('a plain Material linear indicator is drawn as Doxora\'s bar', (
    tester,
  ) async {
    final colors = colorsOf(Brightness.light);
    final shot = await shoot(
      tester,
      const LinearProgressIndicator(value: 0.5),
      width: 200,
    );
    final fill = shot.boundsOf(colors.brandPrimary)!;
    expect(fill.height, closeTo(DoxoraSizes.progressTrack, 0.5));
    expect(fill.width, closeTo(100, 1.5));
    expect(shot.has(colors.bgSurfaceStrong), isTrue);
  });

  test('the earlier component themes are still there', () {
    final theme = DoxoraTheme.light(const Locale('en'));
    expect(theme.filledButtonTheme.style, isNotNull);
    expect(theme.textButtonTheme.style, isNotNull);
    expect(theme.switchTheme, isNotNull);
    expect(theme.sliderTheme.trackHeight, DoxoraSizes.sliderTrack);
    expect(theme.inputDecorationTheme.filled, isTrue);
  });
}
