// What the component tests share: a themed app around one component, and the
// real pixels it paints, read in dp so a size in a test is a size in the token
// file.
import 'dart:typed_data' show ByteData;

import 'package:document_app/core/design/theme.dart';
import 'package:document_app/core/design/tokens.g.dart';
import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Pixels per dp in the shots.
const double shotScale = 3;

const supportedLocales = [Locale('en'), Locale('tr'), Locale('ar')];

DoxoraColorSet colorsOf(Brightness mode) =>
    mode == Brightness.dark ? DoxoraColors.dark : DoxoraColors.light;

/// A themed app around [child], at [locale] and [mode].
Widget themed(
  Widget child, {
  Locale locale = const Locale('en'),
  Brightness mode = Brightness.light,
  double? width,
  Key? boundary,
}) {
  final colors = colorsOf(mode);
  Widget body = width == null ? child : SizedBox(width: width, child: child);
  if (boundary != null) {
    body = RepaintBoundary(
      key: boundary,
      child: ColoredBox(color: colors.bgCanvas, child: body),
    );
  }
  return MaterialApp(
    debugShowCheckedModeBanner: false,
    locale: locale,
    supportedLocales: supportedLocales,
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    theme: DoxoraTheme.light(locale),
    darkTheme: DoxoraTheme.dark(locale),
    themeMode: mode == Brightness.dark ? ThemeMode.dark : ThemeMode.light,
    home: Scaffold(
      backgroundColor: colors.bgCanvas,
      body: Align(alignment: Alignment.topLeft, child: body),
    ),
  );
}

/// Pumps [child] in a themed app, with reduced motion if asked.
Future<void> pumpThemed(
  WidgetTester tester,
  Widget child, {
  Locale locale = const Locale('en'),
  Brightness mode = Brightness.light,
  double? width,
  bool reduced = false,
}) async {
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      FakeAccessibilityFeatures(disableAnimations: reduced);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  await tester.pumpWidget(
    themed(child, locale: locale, mode: mode, width: width),
  );
}

/// The pixels of a component, in dp from its top-left corner.
class Shot {
  Shot(this.width, this.height, this._bytes);

  final int width;
  final int height;
  final ByteData _bytes;

  double get dpWidth => width / shotScale;
  double get dpHeight => height / shotScale;

  Color colorAt(double x, double y) {
    final px = (x * shotScale).floor().clamp(0, width - 1);
    final py = (y * shotScale).floor().clamp(0, height - 1);
    final i = (py * width + px) * 4;
    return Color.fromARGB(
      _bytes.getUint8(i + 3),
      _bytes.getUint8(i),
      _bytes.getUint8(i + 1),
      _bytes.getUint8(i + 2),
    );
  }

  bool _near(Color a, Color b, int tolerance) =>
      ((a.r - b.r) * 255).abs() <= tolerance &&
      ((a.g - b.g) * 255).abs() <= tolerance &&
      ((a.b - b.b) * 255).abs() <= tolerance;

  /// The box, in dp, that holds every pixel of [color] (within [tolerance] of
  /// 255), optionally only looking [within] a rectangle; null if there is none.
  Rect? boundsOf(Color color, {int tolerance = 2, Rect? within}) {
    var left = width, top = height, right = -1, bottom = -1;
    final x0 = within == null ? 0 : (within.left * shotScale).floor();
    final x1 = within == null
        ? width
        : (within.right * shotScale).ceil().clamp(0, width);
    final y0 = within == null ? 0 : (within.top * shotScale).floor();
    final y1 = within == null
        ? height
        : (within.bottom * shotScale).ceil().clamp(0, height);
    for (var y = y0; y < y1; y++) {
      for (var x = x0; x < x1; x++) {
        final i = (y * width + x) * 4;
        final c = Color.fromARGB(
          255,
          _bytes.getUint8(i),
          _bytes.getUint8(i + 1),
          _bytes.getUint8(i + 2),
        );
        if (_near(c, color, tolerance)) {
          if (x < left) left = x;
          if (x > right) right = x;
          if (y < top) top = y;
          if (y > bottom) bottom = y;
        }
      }
    }
    if (right < 0) return null;
    return Rect.fromLTRB(
      left / shotScale,
      top / shotScale,
      (right + 1) / shotScale,
      (bottom + 1) / shotScale,
    );
  }

  /// How many dp of an unbroken run of [color] there are down the column at
  /// [x] dp, the longest one.
  double columnRun(double x, Color color, {int tolerance = 2}) {
    final px = (x * shotScale).floor().clamp(0, width - 1);
    var best = 0, run = 0;
    for (var y = 0; y < height; y++) {
      final i = (y * width + px) * 4;
      final c = Color.fromARGB(
        255,
        _bytes.getUint8(i),
        _bytes.getUint8(i + 1),
        _bytes.getUint8(i + 2),
      );
      if (_near(c, color, tolerance)) {
        run++;
        if (run > best) best = run;
      } else {
        run = 0;
      }
    }
    return best / shotScale;
  }

  bool has(Color color, {int tolerance = 2}) =>
      boundsOf(color, tolerance: tolerance) != null;
}

/// Pumps [child] and returns its pixels. The shot is as wide as [width] dp and
/// as tall as the component.
Future<Shot> shoot(
  WidgetTester tester,
  Widget child, {
  Locale locale = const Locale('en'),
  Brightness mode = Brightness.light,
  double width = 360,
  bool reduced = false,
  Future<void> Function()? settle,
}) async {
  final key = GlobalKey();
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      FakeAccessibilityFeatures(disableAnimations: reduced);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  await tester.pumpWidget(
    themed(child, locale: locale, mode: mode, width: width, boundary: key),
  );
  await tester.pumpAndSettle();
  _lastKey = key;
  return capture(tester, key);
}

GlobalKey? _lastKey;

/// The pixels of the component of the last [shoot], as it is now.
Future<Shot> reshoot(WidgetTester tester) => capture(tester, _lastKey!);

/// The pixels now inside the repaint boundary with [key].
Future<Shot> capture(WidgetTester tester, GlobalKey key) async {
  final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(key));
  final image = (await tester.runAsync(
    () => boundary.toImage(pixelRatio: shotScale),
  ))!;
  final data = (await tester.runAsync(() => image.toByteData()))!;
  return Shot(image.width, image.height, data);
}
