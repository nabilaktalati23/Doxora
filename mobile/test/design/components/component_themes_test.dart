// The Material component themes of Doxora (P2-T8a): a plain Material button,
// switch, slider or text field already wears the identity, in both modes. And
// the guard for the new files: nothing about the look is written by hand.
import 'dart:io';

import 'package:document_app/core/design/components/doxora_slider.dart';
import 'package:document_app/core/design/theme.dart';
import 'package:document_app/core/design/tokens.g.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'harness.dart';

const _en = Locale('en');

ThemeData _theme(Brightness mode) =>
    mode == Brightness.dark ? DoxoraTheme.dark(_en) : DoxoraTheme.light(_en);

void main() {
  for (final mode in Brightness.values) {
    final colors = colorsOf(mode);
    group('the component themes (${mode.name})', () {
      test('filled and tonal buttons: 48 dp, medium corners, no shadow', () {
        final style = _theme(mode).filledButtonTheme.style!;
        expect(
          style.minimumSize!.resolve({}),
          const Size(0, DoxoraSizes.button),
        );
        expect(style.elevation!.resolve({}), 0);
        final shape = style.shape!.resolve({}) as RoundedRectangleBorder;
        expect(shape.borderRadius, BorderRadius.circular(DoxoraRadius.md));
        expect(
          style.padding!.resolve({}),
          const EdgeInsetsDirectional.symmetric(
            horizontal: DoxoraSizes.buttonPadding,
          ),
        );
      });

      test(
        'a disabled filled button is the quiet surface with tertiary text',
        () {
          final style = _theme(mode).filledButtonTheme.style!;
          final off = {WidgetState.disabled};
          expect(style.backgroundColor!.resolve(off), colors.bgSurfaceAlt);
          expect(style.foregroundColor!.resolve(off), colors.textTertiary);
        },
      );

      test('text buttons: Petrol text, 10 dp padding', () {
        final style = _theme(mode).textButtonTheme.style!;
        expect(style.foregroundColor!.resolve({}), colors.brandPrimary);
        expect(
          style.padding!.resolve({}),
          const EdgeInsetsDirectional.symmetric(
            horizontal: DoxoraSizes.buttonTextPadding,
          ),
        );
      });

      test('icon buttons: the text colour, 48 dp', () {
        final style = _theme(mode).iconButtonTheme.style!;
        expect(style.foregroundColor!.resolve({}), colors.textPrimary);
        expect(
          style.minimumSize!.resolve({}),
          const Size.square(DoxoraSizes.touchTarget),
        );
      });

      test('switches: Petrol when on, the strong surface when off', () {
        final theme = _theme(mode).switchTheme;
        final on = {WidgetState.selected};
        expect(theme.trackColor!.resolve(on), colors.brandPrimary);
        expect(theme.thumbColor!.resolve(on), colors.brandOnPrimary);
        expect(theme.trackColor!.resolve({}), colors.bgSurfaceStrong);
        expect(theme.thumbColor!.resolve({}), colors.textTertiary);
      });

      test('sliders: a 4 dp track, Petrol fill, the design thumb', () {
        final theme = _theme(mode).sliderTheme;
        expect(theme.trackHeight, DoxoraSizes.sliderTrack);
        expect(theme.activeTrackColor, colors.brandPrimary);
        expect(theme.inactiveTrackColor, colors.bgSurfaceStrong);
        expect(theme.thumbShape, isA<DoxoraSliderThumbShape>());
        expect(theme.trackShape, isA<DoxoraSliderTrackShape>());
        expect(
          (theme.thumbShape! as DoxoraSliderThumbShape).ringColor,
          colors.bgCanvas,
        );
      });

      test('text fields: a surface, 1 dp outline, 2 dp ring, red on error', () {
        final theme = _theme(mode).inputDecorationTheme;
        expect(theme.filled, isTrue);
        expect(theme.fillColor, colors.bgSurface);
        BorderSide side(InputBorder? b) =>
            (b! as OutlineInputBorder).borderSide;
        expect(side(theme.enabledBorder).color, colors.borderStrong);
        expect(side(theme.enabledBorder).width, DoxoraSizes.outlineWidth);
        expect(side(theme.focusedBorder).color, colors.brandPrimary);
        expect(side(theme.focusedBorder).width, DoxoraSizes.focusRing);
        expect(side(theme.errorBorder).color, colors.errorSolid);
      });
    });
  }

  testWidgets('a plain FilledButton, with no help, is 48 dp and Petrol', (
    tester,
  ) async {
    final colors = colorsOf(Brightness.light);
    final shot = await shoot(
      tester,
      FilledButton(onPressed: () {}, child: const Text('Save')),
    );
    final box = shot.boundsOf(colors.brandPrimary)!;
    expect(box.height, closeTo(DoxoraSizes.button, 0.4));
  });

  testWidgets('a plain Material switch has the colours of the identity', (
    tester,
  ) async {
    final colors = colorsOf(Brightness.light);
    final shot = await shoot(
      tester,
      Switch(value: true, onChanged: (_) {}),
      width: 80,
    );
    expect(shot.has(colors.brandPrimary), isTrue);
  });

  test('the new files write no colour, radius, duration or curve by hand', () {
    final files = [
      File('lib/core/design/component_themes.dart'),
      ...Directory('lib/core/design/components')
          .listSync()
          .whereType<File>()
          .where((f) => f.path.endsWith('.dart')),
    ];
    expect(files.length, greaterThan(8));
    final forbidden = {
      'a colour literal': RegExp(r'Color\(\s*0x'),
      'a named colour': RegExp(r'\bColors\.'),
      'a duration literal': RegExp(r'\bDuration\('),
      'a curve': RegExp(r'\bCurves\.|\bCubic\('),
      'a radius number': RegExp(r'circular\(\s*[0-9]'),
      'a font size': RegExp(r'fontSize\s*:'),
      'a font weight number': RegExp(r'FontWeight\.w[0-9]'),
      'an edge inset number': RegExp(
        r'EdgeInsets[A-Za-z.]*\([^)]*(?<![A-Za-z_0-9.])[1-9][0-9]*(\.[0-9]+)?',
      ),
      'a SizedBox number': RegExp(r'SizedBox\([^)]*(width|height)\s*:\s*[1-9]'),
    };
    final found = <String>[];
    for (final file in files) {
      final lines = file.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        final line = lines[i];
        if (line.trimLeft().startsWith('//') ||
            line.trimLeft().startsWith('///')) {
          continue;
        }
        forbidden.forEach((what, pattern) {
          if (pattern.hasMatch(line)) {
            found.add('${file.path}:${i + 1} has $what: ${line.trim()}');
          }
        });
      }
    }
    expect(found, isEmpty, reason: found.join('\n'));
  });
}
