// Smoke test for the font specimen in tool/font_check.dart: it must build and
// lay out without errors on a phone-sized screen, in light and dark.
import 'dart:ui' show Brightness, Size;

import 'package:flutter/widgets.dart' show Scrollable;
import 'package:flutter_test/flutter_test.dart';

import '../../tool/font_check.dart';

void main() {
  for (final brightness in Brightness.values) {
    testWidgets('the specimen builds in ${brightness.name} mode', (
      tester,
    ) async {
      tester.view
        ..physicalSize = const Size(1080, 2436)
        ..devicePixelRatio = 2.75;
      addTearDown(tester.view.reset);
      tester.platformDispatcher.platformBrightnessTestValue = brightness;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);

      await tester.pumpWidget(const FontCheckApp());

      expect(tester.takeException(), isNull);
      expect(find.text('Readex Pro on this phone'), findsOneWidget);
      // The list builds its rows as they scroll into view, so go to each
      // language in turn.
      // Each of these lines appears once in the specimen.
      for (final line in const [
        'Çalışkan öğrenci İstanbul’da: ığüşöç ĞÜŞİÖÇ',
        'الحروف المتصلة: بيت بنت ثبت يبتسم ولا لأن',
        'System font',
      ]) {
        await tester.scrollUntilVisible(
          find.text(line),
          600,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text(line), findsOneWidget);
      }
      expect(tester.takeException(), isNull);
    });
  }
}
