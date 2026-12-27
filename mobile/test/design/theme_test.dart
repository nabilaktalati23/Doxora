// Tests for DoxoraTheme (P2-T5): Material's colour roles come straight from the
// token file, every text slot is Readex Pro in the Doxora scale, and the theme
// extensions carry the tokens. The token file is read by the test itself.
import 'dart:io';

import 'package:document_app/core/design/extensions/doxora_colors.dart';
import 'package:document_app/core/design/extensions/doxora_elevation.dart';
import 'package:document_app/core/design/extensions/doxora_motion.dart';
import 'package:document_app/core/design/extensions/doxora_radius.dart';
import 'package:document_app/core/design/extensions/doxora_spacing.dart';
import 'package:document_app/core/design/extensions/doxora_text.dart';
import 'package:document_app/core/design/theme.dart';
import 'package:document_app/core/design/tokens.g.dart';
import 'package:document_app/core/design/typography.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'token_json.dart';

/// Material's role -> the colour token it must carry. Written here, apart from
/// the theme, so a wrong mapping in the theme is caught.
const Map<String, String> _roleTokens = {
  'primary': 'brand.primary',
  'onPrimary': 'brand.onPrimary',
  'primaryContainer': 'brand.primaryContainer',
  'onPrimaryContainer': 'brand.onPrimaryContainer',
  // Amber stays out of Material: secondary follows the Petrol brand colours.
  'secondary': 'brand.primary',
  'onSecondary': 'brand.onPrimary',
  'secondaryContainer': 'brand.primaryContainer',
  'onSecondaryContainer': 'brand.onPrimaryContainer',
  'tertiary': 'info.solid',
  'onTertiary': 'info.onSolid',
  'tertiaryContainer': 'info.container',
  'onTertiaryContainer': 'info.onContainer',
  'error': 'error.solid',
  'onError': 'error.onSolid',
  'errorContainer': 'error.container',
  'onErrorContainer': 'error.onContainer',
  'surface': 'bg.surface',
  'onSurface': 'text.primary',
  'onSurfaceVariant': 'text.secondary',
  'surfaceDim': 'bg.canvas',
  'surfaceBright': 'bg.surface',
  'surfaceContainerLowest': 'bg.canvas',
  'surfaceContainerLow': 'bg.surface',
  'surfaceContainer': 'bg.surface',
  'surfaceContainerHigh': 'bg.surfaceAlt',
  'surfaceContainerHighest': 'bg.surfaceStrong',
  'outline': 'border.strong',
  'outlineVariant': 'border.subtle',
  'scrim': 'overlay.scrim',
};

Map<String, Color> _roles(ColorScheme s) => {
  'primary': s.primary,
  'onPrimary': s.onPrimary,
  'primaryContainer': s.primaryContainer,
  'onPrimaryContainer': s.onPrimaryContainer,
  'secondary': s.secondary,
  'onSecondary': s.onSecondary,
  'secondaryContainer': s.secondaryContainer,
  'onSecondaryContainer': s.onSecondaryContainer,
  'tertiary': s.tertiary,
  'onTertiary': s.onTertiary,
  'tertiaryContainer': s.tertiaryContainer,
  'onTertiaryContainer': s.onTertiaryContainer,
  'error': s.error,
  'onError': s.onError,
  'errorContainer': s.errorContainer,
  'onErrorContainer': s.onErrorContainer,
  'surface': s.surface,
  'onSurface': s.onSurface,
  'onSurfaceVariant': s.onSurfaceVariant,
  'surfaceDim': s.surfaceDim,
  'surfaceBright': s.surfaceBright,
  'surfaceContainerLowest': s.surfaceContainerLowest,
  'surfaceContainerLow': s.surfaceContainerLow,
  'surfaceContainer': s.surfaceContainer,
  'surfaceContainerHigh': s.surfaceContainerHigh,
  'surfaceContainerHighest': s.surfaceContainerHighest,
  'outline': s.outline,
  'outlineVariant': s.outlineVariant,
  'scrim': s.scrim,
};

const _en = Locale('en');
const _tr = Locale('tr');
const _ar = Locale('ar');

void main() {
  late Map<String, dynamic> json;
  setUpAll(() => json = loadTokensJson());

  group('colours come from the token file', () {
    for (final mode in const ['light', 'dark']) {
      final isLight = mode == 'light';
      ThemeData theme() =>
          isLight ? DoxoraTheme.light(_en) : DoxoraTheme.dark(_en);

      test('every Material role in $mode equals its token', () {
        final roles = _roles(theme().colorScheme);
        expect(roles.keys.toSet(), _roleTokens.keys.toSet());
        _roleTokens.forEach((role, token) {
          expect(
            roles[role]!.toARGB32(),
            tokenArgb(json, token, mode),
            reason: '$mode $role should be $token',
          );
        });
      });

      test('the inverse roles, shadow and background in $mode', () {
        final scheme = theme().colorScheme;
        final other = isLight ? 'dark' : 'light';
        expect(scheme.brightness, isLight ? Brightness.light : Brightness.dark);
        expect(
          scheme.inverseSurface.toARGB32(),
          tokenArgb(json, 'bg.surface', other),
        );
        expect(
          scheme.onInverseSurface.toARGB32(),
          tokenArgb(json, 'text.primary', other),
        );
        expect(
          scheme.inversePrimary.toARGB32(),
          tokenArgb(json, 'brand.primary', other),
        );
        expect(
          scheme.shadow.toARGB32(),
          isLight
              ? paletteArgb(json, 'neutral', '900')
              : paletteArgb(json, 'night', '950'),
        );
        // The screen is the canvas, not the surface.
        expect(
          theme().scaffoldBackgroundColor.toARGB32(),
          tokenArgb(json, 'bg.canvas', mode),
        );
        // No tonal tint: the colour is the surface's, fully transparent.
        expect(scheme.surfaceTint.a, 0);
        expect(
          scheme.surfaceTint.toARGB32() & 0xFFFFFF,
          tokenArgb(json, 'bg.surface', mode) & 0xFFFFFF,
        );
      });

      test(
        'the theme holds no colour that is not in the token file ($mode)',
        () {
          final allowed = allTokenColors(json);
          final data = theme();
          final colours = <String, Color>{
            ..._roles(data.colorScheme),
            'inverseSurface': data.colorScheme.inverseSurface,
            'onInverseSurface': data.colorScheme.onInverseSurface,
            'inversePrimary': data.colorScheme.inversePrimary,
            'shadow': data.colorScheme.shadow,
            'scaffold': data.scaffoldBackgroundColor,
            'divider': data.dividerColor,
            'icon': data.iconTheme.color!,
            'appBar background': data.appBarTheme.backgroundColor!,
            'appBar foreground': data.appBarTheme.foregroundColor!,
            'listTile icon': data.listTileTheme.iconColor!,
            'listTile title': data.listTileTheme.titleTextStyle!.color!,
            'listTile subtitle': data.listTileTheme.subtitleTextStyle!.color!,
            'listTile selected': data.listTileTheme.selectedColor!,
          };
          colours.forEach((name, colour) {
            expect(allowed, contains(colour.toARGB32()), reason: '$mode $name');
          });
        },
      );

      test('Amber is not given to any Material role in $mode', () {
        final amber = {
          for (final step in ((json['primitive'] as Map)['marker'] as Map).keys)
            paletteArgb(json, 'marker', step as String),
        };
        _roles(theme().colorScheme).forEach((role, colour) {
          expect(
            amber,
            isNot(contains(colour.toARGB32())),
            reason: '$mode $role is Amber',
          );
        });
      });
    }

    test('the state layers use the opacities of the token file', () {
      final state = json['state'] as Map;
      final theme = DoxoraTheme.light(_en);
      expect(
        theme.hoverColor.a,
        closeTo((state['hover'] as num).toDouble(), 0.005),
      );
      expect(
        theme.focusColor.a,
        closeTo((state['focus'] as num).toDouble(), 0.005),
      );
      expect(
        theme.highlightColor.a,
        closeTo((state['pressed'] as num).toDouble(), 0.005),
      );
      expect(
        theme.splashColor.a,
        closeTo((state['pressed'] as num).toDouble(), 0.005),
      );
    });

    test('the theme code writes no colour literal of its own', () {
      final files = [
        File('lib/core/design/theme.dart'),
        File('lib/core/design/typography.dart'),
        ...Directory('lib/core/design/extensions').listSync().whereType<File>(),
      ];
      for (final file in files) {
        final text = file.readAsStringSync();
        expect(text, isNot(contains('Color(0x')), reason: file.path);
        // Flutter's named colours, not DoxoraColors.
        expect(
          RegExp(r'(?<![A-Za-z])Colors\.').hasMatch(text),
          isFalse,
          reason: file.path,
        );
        expect(text, isNot(contains('Color.fromARGB')), reason: file.path);
        expect(text, isNot(contains('Color.fromRGBO')), reason: file.path);
      }
    });
  });

  group('Readex Pro is in every text slot', () {
    Map<String, TextStyle?> slots(TextTheme t) => {
      'displayLarge': t.displayLarge,
      'displayMedium': t.displayMedium,
      'displaySmall': t.displaySmall,
      'headlineLarge': t.headlineLarge,
      'headlineMedium': t.headlineMedium,
      'headlineSmall': t.headlineSmall,
      'titleLarge': t.titleLarge,
      'titleMedium': t.titleMedium,
      'titleSmall': t.titleSmall,
      'bodyLarge': t.bodyLarge,
      'bodyMedium': t.bodyMedium,
      'bodySmall': t.bodySmall,
      'labelLarge': t.labelLarge,
      'labelMedium': t.labelMedium,
      'labelSmall': t.labelSmall,
    };

    /// The Doxora step each Material slot carries.
    Map<String, TextStyle> expected(DoxoraTextStyles s) => {
      'displayLarge': s.display,
      'displayMedium': s.display,
      'displaySmall': s.display,
      'headlineLarge': s.display,
      'headlineMedium': s.display,
      'headlineSmall': s.title,
      'titleLarge': s.title,
      'titleMedium': s.headline,
      'titleSmall': s.labelLarge,
      'bodyLarge': s.body,
      'bodyMedium': s.body,
      'bodySmall': s.bodySmall,
      'labelLarge': s.labelLarge,
      'labelMedium': s.label,
      'labelSmall': s.caption,
    };

    for (final entry in {
      'English': _en,
      'Turkish': _tr,
      'Arabic': _ar,
    }.entries) {
      for (final mode in const ['light', 'dark']) {
        test('${entry.key}, $mode: all fifteen slots', () {
          final theme = mode == 'light'
              ? DoxoraTheme.light(entry.value)
              : DoxoraTheme.dark(entry.value);
          final styles = DoxoraTextStyles.forLocale(entry.value);
          final want = expected(styles);
          final textColour = tokenArgb(json, 'text.primary', mode);
          for (final textTheme in [theme.textTheme, theme.primaryTextTheme]) {
            slots(textTheme).forEach((slot, style) {
              expect(style, isNotNull, reason: slot);
              expect(style!.fontFamily, 'Readex Pro', reason: slot);
              expect(style.fontSize, want[slot]!.fontSize, reason: slot);
              expect(style.fontWeight, want[slot]!.fontWeight, reason: slot);
              expect(style.height, want[slot]!.height, reason: slot);
              expect(
                style.letterSpacing,
                want[slot]!.letterSpacing,
                reason: slot,
              );
              expect(style.color!.toARGB32(), textColour, reason: slot);
            });
          }
        });
      }
    }

    test('Arabic is one size step up with more leading and no tracking', () {
      final latin = DoxoraTheme.light(_en).textTheme;
      final arabic = DoxoraTheme.light(_ar).textTheme;
      expect(latin.bodyMedium!.fontSize, 15);
      expect(arabic.bodyMedium!.fontSize, 16);
      expect(arabic.bodyMedium!.height! * 16, closeTo(22 * 1.15, 1e-9));
      expect(arabic.headlineMedium!.letterSpacing, 0);
      expect(latin.headlineMedium!.letterSpacing, closeTo(-0.56, 1e-9));
    });

    test('the font family is also set on the theme itself', () {
      expect(
        DoxoraTheme.light(_en).textTheme.bodyMedium!.fontFamily,
        'Readex Pro',
      );
      expect(DoxoraTypography.familyPrimary, 'Readex Pro');
    });

    test('a theme is built once per mode and script', () {
      expect(identical(DoxoraTheme.light(_en), DoxoraTheme.light(_tr)), isTrue);
      expect(identical(DoxoraTheme.dark(_en), DoxoraTheme.dark(_tr)), isTrue);
      expect(
        identical(DoxoraTheme.light(_en), DoxoraTheme.light(_ar)),
        isFalse,
      );
      expect(identical(DoxoraTheme.light(_en), DoxoraTheme.dark(_en)), isFalse);
    });
  });

  group('the theme extensions carry the tokens', () {
    test('colours, text, elevation in each mode', () {
      for (final isLight in [true, false]) {
        final theme = isLight ? DoxoraTheme.light(_ar) : DoxoraTheme.dark(_ar);
        expect(
          theme.extension<DoxoraColorsTheme>()!.colors,
          isLight ? DoxoraColors.light : DoxoraColors.dark,
        );
        expect(
          theme.extension<DoxoraElevationTheme>()!.shadows,
          isLight ? DoxoraElevation.light : DoxoraElevation.dark,
        );
        final text = theme.extension<DoxoraTextTheme>()!.styles;
        expect(text.arabic, isTrue);
        expect(text.reading.fontSize, DoxoraTypography.reading.size + 1);
      }
      expect(
        DoxoraTheme.light(_en).extension<DoxoraTextTheme>()!.styles.arabic,
        isFalse,
      );
    });

    test('every spacing, size and radius equals its token', () {
      final theme = DoxoraTheme.light(_en);
      final spacing = theme.extension<DoxoraSpacingTheme>()!;
      final radius = theme.extension<DoxoraRadiusTheme>()!;
      final registry = DoxoraTokens.registry;
      final spacingValues = {
        '0': spacing.s0,
        '1': spacing.s1,
        '2': spacing.s2,
        '3': spacing.s3,
        '4': spacing.s4,
        '5': spacing.s5,
        '6': spacing.s6,
        '8': spacing.s8,
        '10': spacing.s10,
        '12': spacing.s12,
        '16': spacing.s16,
      };
      spacingValues.forEach(
        (step, value) =>
            expect(value, registry['spacing.$step'], reason: 'spacing.$step'),
      );
      final sizeValues = {
        'touchTarget': spacing.touchTarget,
        'icon': spacing.icon,
        'iconSmall': spacing.iconSmall,
        'iconLarge': spacing.iconLarge,
        'appBar': spacing.appBar,
        'appBarLarge': spacing.appBarLarge,
        'navBar': spacing.navBar,
        'fab': spacing.fab,
        'button': spacing.button,
        'buttonLarge': spacing.buttonLarge,
        'chip': spacing.chip,
        'field': spacing.field,
        'listRow': spacing.listRow,
        'gutter': spacing.gutter,
        'gutterWide': spacing.gutterWide,
        'wideBreakpoint': spacing.wideBreakpoint,
        'docThumb.w': spacing.docThumbW,
        'docThumb.h': spacing.docThumbH,
        'docRatio': spacing.docRatio,
        'buttonSmall': spacing.buttonSmall,
        'buttonPadding': spacing.buttonPadding,
        'buttonSmallPadding': spacing.buttonSmallPadding,
        'buttonTextPadding': spacing.buttonTextPadding,
        'chipPadding': spacing.chipPadding,
        'chipGap': spacing.chipGap,
        'chipIcon': spacing.chipIcon,
        'segmentedPadding': spacing.segmentedPadding,
        'segmentedItem': spacing.segmentedItem,
        'fieldPaddingTop': spacing.fieldPaddingTop,
        'fieldPaddingBottom': spacing.fieldPaddingBottom,
        'fieldLabelGap': spacing.fieldLabelGap,
        'outlineWidth': spacing.outlineWidth,
        'focusRing': spacing.focusRing,
        'searchIcon': spacing.searchIcon,
        'searchClear': spacing.searchClear,
        'switchWidth': spacing.switchWidth,
        'switchHeight': spacing.switchHeight,
        'switchThumb': spacing.switchThumb,
        'switchInset': spacing.switchInset,
        'sliderTrack': spacing.sliderTrack,
        'sliderThumb': spacing.sliderThumb,
        'sliderThumbRing': spacing.sliderThumbRing,
        'sliderLabelWidth': spacing.sliderLabelWidth,
        'sliderValueWidth': spacing.sliderValueWidth,
        'controlRow': spacing.controlRow,
        'clearIcon': spacing.clearIcon,
        'listGap': spacing.listGap,
        'listPaddingEnd': spacing.listPaddingEnd,
        'listMetaSeparator': spacing.listMetaSeparator,
        'rowIcon': spacing.rowIcon,
        'metaIcon': spacing.metaIcon,
        'groupIconTile': spacing.groupIconTile,
        'groupHeaderPaddingTop': spacing.groupHeaderPaddingTop,
        'groupHeaderPaddingBottom': spacing.groupHeaderPaddingBottom,
        'sectionPaddingBottom': spacing.sectionPaddingBottom,
        'highlightRadius': spacing.highlightRadius,
        'highlightPadding': spacing.highlightPadding,
        'highlightUnderline': spacing.highlightUnderline,
        'sheetHandleWidth': spacing.sheetHandleWidth,
        'sheetHandleHeight': spacing.sheetHandleHeight,
        'sheetPaddingTop': spacing.sheetPaddingTop,
        'sheetPaddingBottom': spacing.sheetPaddingBottom,
        'sheetGap': spacing.sheetGap,
        'overlayMaxWidth': spacing.overlayMaxWidth,
        'progressTrack': spacing.progressTrack,
        'scanBracketLength': spacing.scanBracketLength,
        'scanBracketStroke': spacing.scanBracketStroke,
        'scanEdgeStroke': spacing.scanEdgeStroke,
        'scanDash': spacing.scanDash,
        'scanDashGap': spacing.scanDashGap,
        'heroBracketSize': spacing.heroBracketSize,
        'heroBracketStroke': spacing.heroBracketStroke,
        'heroBracketRadius': spacing.heroBracketRadius,
        'heroBracketInset': spacing.heroBracketInset,
        'stateIconTile': spacing.stateIconTile,
        'skeletonTitleShare': spacing.skeletonTitleShare,
        'skeletonMetaShare': spacing.skeletonMetaShare,
      };
      sizeValues.forEach(
        (name, value) =>
            expect(value, registry['size.$name'], reason: 'size.$name'),
      );
      final radiusValues = {
        'xs': radius.xs,
        'sm': radius.sm,
        'md': radius.md,
        'lg': radius.lg,
        'xl': radius.xl,
        'full': radius.full,
      };
      radiusValues.forEach(
        (name, value) =>
            expect(value, registry['radius.$name'], reason: 'radius.$name'),
      );
      // Together these are every spacing, size and radius token.
      final tokenKeys = registry.keys.where(
        (k) =>
            k.startsWith('spacing.') ||
            k.startsWith('size.') ||
            k.startsWith('radius.'),
      );
      expect(
        tokenKeys.length,
        spacingValues.length + sizeValues.length + radiusValues.length,
      );
    });

    test('the themes also carry the component sizes the screens will use', () {
      final theme = DoxoraTheme.light(_en);
      expect(theme.iconTheme.size, DoxoraSizes.icon);
      expect(theme.appBarTheme.toolbarHeight, DoxoraSizes.appBar);
      expect(theme.extension<DoxoraMotionTheme>(), isNotNull);
    });

    test('the colour extension blends between light and dark', () {
      final light = DoxoraColorsTheme(DoxoraColors.light);
      final dark = DoxoraColorsTheme(DoxoraColors.dark);
      // A blend is a new set, so compare role by role (a few that differ most).
      for (final (t, expected) in [
        (0.0, DoxoraColors.light),
        (1.0, DoxoraColors.dark),
      ]) {
        final blended = light.lerp(dark, t).colors;
        expect(blended.bgCanvas, expected.bgCanvas, reason: 't=$t');
        expect(blended.brandPrimary, expected.brandPrimary, reason: 't=$t');
        expect(blended.textPrimary, expected.textPrimary, reason: 't=$t');
        expect(blended.overlayScrim, expected.overlayScrim, reason: 't=$t');
        expect(blended.accentMarker, expected.accentMarker, reason: 't=$t');
      }
      final mid = light.lerp(dark, 0.5).colors;
      expect(
        mid.brandPrimary,
        Color.lerp(
          DoxoraColors.light.brandPrimary,
          DoxoraColors.dark.brandPrimary,
          0.5,
        ),
      );
      expect(
        mid.textPrimary,
        Color.lerp(
          DoxoraColors.light.textPrimary,
          DoxoraColors.dark.textPrimary,
          0.5,
        ),
      );
    });

    test('the elevation extension blends between light and dark', () {
      final light = DoxoraElevationTheme(DoxoraElevation.light);
      final dark = DoxoraElevationTheme(DoxoraElevation.dark);
      expect(
        light.lerp(dark, 0).shadows.raised.single.color,
        DoxoraElevation.light.raised.single.color,
      );
      expect(
        light.lerp(dark, 1).shadows.floating.length,
        DoxoraElevation.dark.floating.length,
      );
    });
  });
}
