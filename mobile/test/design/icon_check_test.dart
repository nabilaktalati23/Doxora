// Smoke test for the icon sheet in tool/icon_check.dart: it builds, shows every
// icon and lays out without errors on a phone-sized screen, in light and dark.
import 'package:document_app/core/design/icons/icons.g.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../tool/icon_check.dart';

void main() {
  for (final brightness in Brightness.values) {
    testWidgets('the icon sheet builds in ${brightness.name} mode', (
      tester,
    ) async {
      tester.view
        ..physicalSize = const Size(1080, 2436)
        ..devicePixelRatio = 2.75;
      addTearDown(tester.view.reset);
      tester.platformDispatcher.platformBrightnessTestValue = brightness;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);

      await tester.pumpWidget(const IconCheckApp());

      expect(tester.takeException(), isNull);
      expect(find.text('Doxora icons'), findsOneWidget);
      // The list builds what is on screen; scroll down to the last section.
      await tester.scrollUntilVisible(
        find.text('Today in the app, and the Doxora icon'),
        800,
        scrollable: find.byType(Scrollable).first,
      );
      expect(tester.takeException(), isNull);
      expect(find.text('gear'), findsWidgets);
      expect(DoxoraIcons.values.length, 48);
    });
  }
}
