// The title bar of the main screens (core/layout/screen_title_bar.dart): the
// buttons sit beside the title when there is room, and above it when large text
// on a narrow screen would otherwise cut the title into pieces.
import 'package:document_app/core/design/theme.dart';
import 'package:document_app/core/layout/screen_title_bar.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Future<void> _pump(
  WidgetTester tester, {
  required double textScale,
  required double width,
  int buttons = 4,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = Size(width, 600);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: DoxoraTheme.light(const Locale('en')),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: Scaffold(
        body: ScreenTitleBar(
          title: 'Files',
          actions: [
            for (var i = 0; i < buttons; i++)
              SizedBox(key: Key('b$i'), width: 48, height: 48),
          ],
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('with room, the buttons are on the same line as the title', (
    tester,
  ) async {
    await _pump(tester, textScale: 1, width: 360);
    final title = tester.getRect(find.text('Files'));
    final button = tester.getRect(find.byKey(const Key('b0')));
    expect(button.top, lessThan(title.bottom));
    expect(button.left, greaterThanOrEqualTo(title.right));
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'with large text on a narrow screen, the buttons go above the title and the title stays whole',
    (tester) async {
      await _pump(tester, textScale: 2, width: 320);
      final title = tester.getRect(find.text('Files'));
      final button = tester.getRect(find.byKey(const Key('b0')));
      expect(button.bottom, lessThanOrEqualTo(title.top + 1));
      // One line: the title is not cut into pieces.
      expect(title.height, lessThan(120));
      expect(find.byKey(const Key('b3')), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
