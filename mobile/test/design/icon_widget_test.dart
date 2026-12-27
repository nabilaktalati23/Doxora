// DoxoraIcon (P2-T7): what it draws, at every size, in every colour, active or
// not, left to right and right to left, and what a screen reader hears. The
// tests look at the real pixels the icon paints.
import 'dart:math' as math;
import 'dart:typed_data' show ByteData;
import 'dart:ui' as ui;

import 'package:document_app/core/design/icons/doxora_icon.dart';
import 'package:document_app/core/design/icons/icons.g.dart';
import 'package:document_app/core/design/theme.dart';
import 'package:document_app/core/design/tokens.g.dart';
import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Pixels per dp in the images below: a 24 dp icon is 96 pixels across.
const double _ratio = 4;

/// How many levels (of 255) a mirrored picture may differ by, from anti-aliasing.
const int _mirrorTolerance = 16;

class _Pixels {
  _Pixels(this.width, this.height, this.bytes);

  final int width;
  final int height;
  final ByteData bytes;

  int _at(int x, int y) => (y * width + x) * 4;
  int alpha(int x, int y) => bytes.getUint8(_at(x, y) + 3);
  (int, int, int) rgb(int x, int y) => (
    bytes.getUint8(_at(x, y)),
    bytes.getUint8(_at(x, y) + 1),
    bytes.getUint8(_at(x, y) + 2),
  );

  /// How many pixels have any ink.
  int get ink {
    var n = 0;
    for (var i = 3; i < bytes.lengthInBytes; i += 4) {
      if (bytes.getUint8(i) > 0) n++;
    }
    return n;
  }

  /// True if any pixel on the border of the image has ink: something clipped.
  bool get touchesBorder {
    for (var i = 0; i < width; i++) {
      if (alpha(i, 0) > 0 || alpha(i, height - 1) > 0) return true;
    }
    for (var j = 0; j < height; j++) {
      if (alpha(0, j) > 0 || alpha(width - 1, j) > 0) return true;
    }
    return false;
  }

  /// The ink bounding box, in pixels: left, top, right, bottom.
  (int, int, int, int) get inkBounds {
    var left = width, top = height, right = -1, bottom = -1;
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        if (alpha(x, y) > 0) {
          left = math.min(left, x);
          right = math.max(right, x);
          top = math.min(top, y);
          bottom = math.max(bottom, y);
        }
      }
    }
    return (left, top, right, bottom);
  }

  bool sameAs(_Pixels other) {
    if (width != other.width || height != other.height) return false;
    for (var i = 0; i < bytes.lengthInBytes; i++) {
      if (bytes.getUint8(i) != other.bytes.getUint8(i)) return false;
    }
    return true;
  }

  /// The largest difference in any channel between this image mirrored left
  /// to right and [other]. Zero for a perfect mirror image; anti-aliasing can
  /// round a pixel differently on the two sides, by a level or two.
  int mirrorDifference(_Pixels other) {
    if (width != other.width || height != other.height) return 255;
    var worst = 0;
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        for (var c = 0; c < 4; c++) {
          final d =
              (bytes.getUint8(_at(x, y) + c) -
                      other.bytes.getUint8(other._at(width - 1 - x, y) + c))
                  .abs();
          worst = math.max(worst, d);
        }
      }
    }
    return worst;
  }
}

/// Draws [icon] in a theme and a text direction and returns its pixels.
Future<_Pixels> _render(
  WidgetTester tester,
  Widget icon, {
  TextDirection direction = TextDirection.ltr,
  Brightness brightness = Brightness.light,
  IconThemeData? iconTheme,
}) async {
  final key = GlobalKey();
  final theme = brightness == Brightness.light
      ? DoxoraTheme.light(const Locale('en'))
      : DoxoraTheme.dark(const Locale('en'));
  Widget tree = Align(
    alignment: Alignment.topLeft,
    child: RepaintBoundary(key: key, child: icon),
  );
  if (iconTheme != null) tree = IconTheme(data: iconTheme, child: tree);
  await tester.pumpWidget(
    Directionality(
      textDirection: direction,
      child: Theme(data: theme, child: tree),
    ),
  );
  final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(key));
  final image = (await tester.runAsync(
    () => boundary.toImage(pixelRatio: _ratio),
  ))!;
  final data = (await tester.runAsync(
    () => image.toByteData(format: ui.ImageByteFormat.rawRgba),
  ))!;
  return _Pixels(image.width, image.height, data);
}

/// The pixel at a point of the 24 grid, for an icon drawn at [size] dp.
(int, int) _at(double gridX, double gridY, {double size = 24}) => (
  (gridX / DoxoraIconStyle.grid * size * _ratio).round(),
  (gridY / DoxoraIconStyle.grid * size * _ratio).round(),
);

void main() {
  group('size', () {
    testWidgets(
      'is the theme size, which is the token size, until it is given',
      (tester) async {
        await _render(tester, DoxoraIcon(DoxoraIcons.plus));
        expect(tester.getSize(find.byType(DoxoraIcon)), const Size.square(24));
        expect(DoxoraSizes.icon, 24);
      },
    );

    testWidgets('follows an IconTheme, and an explicit size wins', (
      tester,
    ) async {
      await _render(
        tester,
        DoxoraIcon(DoxoraIcons.plus),
        iconTheme: const IconThemeData(size: 32),
      );
      expect(tester.getSize(find.byType(DoxoraIcon)), const Size.square(32));
      await _render(
        tester,
        DoxoraIcon(DoxoraIcons.plus, size: 20),
        iconTheme: const IconThemeData(size: 32),
      );
      expect(tester.getSize(find.byType(DoxoraIcon)), const Size.square(20));
    });

    testWidgets(
      'the three token sizes draw the same icon, scaled with its stroke',
      (tester) async {
        final small = await _render(
          tester,
          DoxoraIcon(DoxoraIcons.checkCircle, size: DoxoraSizes.iconSmall),
        );
        final base = await _render(
          tester,
          DoxoraIcon(DoxoraIcons.checkCircle, size: DoxoraSizes.icon),
        );
        final large = await _render(
          tester,
          DoxoraIcon(DoxoraIcons.checkCircle, size: DoxoraSizes.iconLarge),
        );
        expect(small.width, (DoxoraSizes.iconSmall * _ratio).round());
        expect(large.width, (DoxoraSizes.iconLarge * _ratio).round());
        // The ink is as wide as the icon is, so the proportions are kept.
        double inkWidth(_Pixels p) {
          final (l, _, r, _) = p.inkBounds;
          return (r - l + 1) / p.width;
        }

        expect(inkWidth(small), closeTo(inkWidth(base), 0.02));
        expect(inkWidth(large), closeTo(inkWidth(base), 0.02));
      },
    );

    for (final size in [
      DoxoraSizes.iconSmall,
      DoxoraSizes.icon,
      DoxoraSizes.iconLarge,
    ]) {
      testWidgets(
        'all 48 icons paint at $size dp, with ink, and nothing is clipped',
        (tester) async {
          for (final icon in DoxoraIcons.values) {
            final pixels = await _render(tester, DoxoraIcon(icon, size: size));
            expect(pixels.ink, greaterThan(0), reason: '${icon.name} at $size');
            expect(
              pixels.touchesBorder,
              isFalse,
              reason: '${icon.name} at $size is cut at its edge',
            );
          }
        },
      );
    }
  });

  group('colour', () {
    testWidgets('an explicit colour, fully opaque on a stroke', (tester) async {
      final petrol = DoxoraPalette.petrol700;
      final pixels = await _render(
        tester,
        DoxoraIcon(DoxoraIcons.plus, color: petrol),
      );
      final (x, y) = _at(12, 12);
      expect(pixels.alpha(x, y), 255);
      final (r, g, b) = pixels.rgb(x, y);
      expect(
        (r, g, b),
        (
          (petrol.r * 255).round(),
          (petrol.g * 255).round(),
          (petrol.b * 255).round(),
        ),
      );
    });

    testWidgets(
      'without one, the IconTheme colour: the text colour of the theme',
      (tester) async {
        for (final brightness in Brightness.values) {
          final pixels = await _render(
            tester,
            DoxoraIcon(DoxoraIcons.plus),
            brightness: brightness,
          );
          final colors = brightness == Brightness.light
              ? DoxoraColors.light
              : DoxoraColors.dark;
          final (x, y) = _at(12, 12);
          final (r, g, b) = pixels.rgb(x, y);
          expect(
            (r, g, b),
            (
              (colors.textPrimary.r * 255).round(),
              (colors.textPrimary.g * 255).round(),
              (colors.textPrimary.b * 255).round(),
            ),
            reason: brightness.name,
          );
        }
      },
    );

    testWidgets('the opacity of the IconTheme is applied', (tester) async {
      final pixels = await _render(
        tester,
        DoxoraIcon(DoxoraIcons.plus, color: DoxoraPalette.petrol700),
        iconTheme: const IconThemeData(opacity: 0.5),
      );
      final (x, y) = _at(12, 12);
      expect(pixels.alpha(x, y), inInclusiveRange(126, 130));
    });

    testWidgets('a different colour is a different picture', (tester) async {
      final a = await _render(
        tester,
        DoxoraIcon(DoxoraIcons.scan, color: DoxoraPalette.petrol700),
      );
      final b = await _render(
        tester,
        DoxoraIcon(DoxoraIcons.scan, color: DoxoraPalette.marker500),
      );
      expect(a.sameAs(b), isFalse);
    });
  });

  group('shapes', () {
    testWidgets(
      'the stroke is the stroke of the design, scaled with the icon',
      (tester) async {
        for (final size in [
          DoxoraSizes.iconSmall,
          DoxoraSizes.icon,
          DoxoraSizes.iconLarge,
        ]) {
          final pixels = await _render(
            tester,
            DoxoraIcon(
              DoxoraIcons.plus,
              size: size,
              color: DoxoraPalette.petrol700,
            ),
          );
          // A row across the vertical bar of the plus: the ink adds up to the width.
          final (centre, row) = _at(12, 8, size: size);
          var covered = 0.0;
          for (var x = centre - 12; x <= centre + 12; x++) {
            covered += pixels.alpha(x, row) / 255;
          }
          final expected =
              DoxoraIconStyle.strokeWidth *
              size /
              DoxoraIconStyle.grid *
              _ratio;
          expect(covered, closeTo(expected, 0.35), reason: '$size dp');
        }
      },
    );

    testWidgets(
      'only the four tonal icons change when active, by the tonal opacity',
      (tester) async {
        final changed = <String>[];
        for (final icon in DoxoraIcons.values) {
          final idle = await _render(
            tester,
            DoxoraIcon(icon, color: DoxoraPalette.petrol700),
          );
          final active = await _render(
            tester,
            DoxoraIcon(icon, color: DoxoraPalette.petrol700, active: true),
          );
          if (!idle.sameAs(active)) changed.add(icon.name);
        }
        expect(changed, ['home', 'tools', 'folder', 'lock']);

        final idle = await _render(
          tester,
          DoxoraIcon(DoxoraIcons.home, color: DoxoraPalette.petrol700),
        );
        final active = await _render(
          tester,
          DoxoraIcon(
            DoxoraIcons.home,
            color: DoxoraPalette.petrol700,
            active: true,
          ),
        );
        final (x, y) = _at(
          12,
          14,
        ); // inside the body of the house, away from its outline
        expect(idle.alpha(x, y), 0);
        expect(
          active.alpha(x, y),
          closeTo(DoxoraIconStyle.tonalOpacity * 255, 2),
        );
      },
    );

    testWidgets('solid shapes are filled with the colour and have no outline', (
      tester,
    ) async {
      final more = await _render(
        tester,
        DoxoraIcon(DoxoraIcons.more, color: DoxoraPalette.petrol700),
      );
      final (x, y) = _at(12, 12);
      expect(more.alpha(x, y), 255, reason: 'the middle dot');
      final adjust = await _render(
        tester,
        DoxoraIcon(DoxoraIcons.adjust, color: DoxoraPalette.petrol700),
      );
      final (right, row) = _at(15, 12);
      final (left, _) = _at(9, 12);
      expect(adjust.alpha(right, row), 255, reason: 'the filled half');
      expect(adjust.alpha(left, row), 0, reason: 'the empty half');
    });

    testWidgets('the gear has its ring cut into the dashes of the design', (
      tester,
    ) async {
      final pixels = await _render(
        tester,
        DoxoraIcon(DoxoraIcons.gear, color: DoxoraPalette.petrol700),
      );
      // Walk round the ring at its middle radius, from the start of the dashes
      // (the right, then clockwise) and count where a dash begins.
      const radius = 7.7;
      const on = 2.35, off = 2.38; // typed from icons.js
      final circumference = 2 * math.pi * radius;
      final period = on + off;
      final starts = (circumference / period).ceil();
      final lastReachesTheStart = (starts - 1) * period + on >= circumference;
      final expectedArcs = lastReachesTheStart ? starts - 1 : starts;

      const steps = 1440;
      final ink = <bool>[
        for (var i = 0; i < steps; i++)
          () {
            final angle = 2 * math.pi * i / steps;
            final (x, y) = _at(
              12 + radius * math.cos(angle),
              12 + radius * math.sin(angle),
            );
            return pixels.alpha(x, y) > 128;
          }(),
      ];
      var arcs = 0;
      for (var i = 0; i < steps; i++) {
        if (ink[i] && !ink[(i + steps - 1) % steps]) arcs++;
      }
      expect(arcs, expectedArcs);
      // The first dash starts at the right and runs clockwise; the first gap follows it.
      double angleOf(double arc) => arc / radius;
      bool inkAt(double radians) {
        final (x, y) = _at(
          12 + radius * math.cos(radians),
          12 + radius * math.sin(radians),
        );
        return pixels.alpha(x, y) > 128;
      }

      expect(
        inkAt(angleOf(on / 2)),
        isTrue,
        reason: 'the middle of the first dash',
      );
      expect(
        inkAt(angleOf(on + off / 2)),
        isFalse,
        reason: 'the middle of the first gap',
      );
      expect(
        inkAt(angleOf(period + on / 2)),
        isTrue,
        reason: 'the middle of the second dash',
      );
    });
  });

  group('right to left', () {
    testWidgets(
      'back and chev mirror, and the picture is the exact mirror image',
      (tester) async {
        for (final icon in [DoxoraIcons.back, DoxoraIcons.chev]) {
          final ltr = await _render(tester, DoxoraIcon(icon));
          final rtl = await _render(
            tester,
            DoxoraIcon(icon),
            direction: TextDirection.rtl,
          );
          expect(ltr.sameAs(rtl), isFalse, reason: icon.name);
          expect(
            ltr.mirrorDifference(rtl),
            lessThanOrEqualTo(_mirrorTolerance),
            reason: icon.name,
          );
        }
      },
    );

    testWidgets('every other icon is the same in both directions', (
      tester,
    ) async {
      for (final icon in DoxoraIcons.values.where((i) => !i.mirrorsInRtl)) {
        final ltr = await _render(tester, DoxoraIcon(icon));
        final rtl = await _render(
          tester,
          DoxoraIcon(icon),
          direction: TextDirection.rtl,
        );
        expect(ltr.sameAs(rtl), isTrue, reason: icon.name);
      }
    });

    testWidgets(
      'mirrorInRtl overrides the icon, both ways, and only in right to left',
      (tester) async {
        final backLtr = await _render(tester, DoxoraIcon(DoxoraIcons.back));
        final backKept = await _render(
          tester,
          DoxoraIcon(DoxoraIcons.back, mirrorInRtl: false),
          direction: TextDirection.rtl,
        );
        expect(backKept.sameAs(backLtr), isTrue);

        final editLtr = await _render(tester, DoxoraIcon(DoxoraIcons.edit));
        final editRtl = await _render(
          tester,
          DoxoraIcon(DoxoraIcons.edit, mirrorInRtl: true),
          direction: TextDirection.rtl,
        );
        expect(
          editLtr.mirrorDifference(editRtl),
          lessThanOrEqualTo(_mirrorTolerance),
        );
        final editForced = await _render(
          tester,
          DoxoraIcon(DoxoraIcons.edit, mirrorInRtl: true),
        );
        expect(
          editForced.sameAs(editLtr),
          isTrue,
          reason: 'left to right is never mirrored',
        );
      },
    );
  });

  group('what a screen reader hears', () {
    testWidgets('a bare icon is decoration: no label, nothing to read', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await _render(tester, DoxoraIcon(DoxoraIcons.scan));
      expect(find.bySemanticsLabel(RegExp('.+')), findsNothing);
      handle.dispose();
    });

    testWidgets('with a label it is one image with that label', (tester) async {
      final handle = tester.ensureSemantics();
      await _render(
        tester,
        DoxoraIcon(DoxoraIcons.scan, semanticLabel: 'Scan a document'),
      );
      expect(find.bySemanticsLabel('Scan a document'), findsOneWidget);
      final node = tester.getSemantics(
        find.bySemanticsLabel('Scan a document'),
      );
      expect(node.flagsCollection.isImage, isTrue);
      handle.dispose();
    });
  });
}
