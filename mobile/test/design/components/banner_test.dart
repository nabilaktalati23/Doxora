// DoxoraBanner (P2-T8d): the bar of a failed operation, its action and close
// button, how it arrives, that it never leaves by itself, light and dark,
// three languages, a screen reader, reduced motion.
import 'package:document_app/core/design/components/doxora_banner.dart';
import 'package:document_app/core/design/components/doxora_icon_button.dart';
import 'package:document_app/core/design/tokens.g.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'harness.dart';

Widget _banner({
  String title = 'Can\'t open the PDF',
  String? message = 'It is protected with a password.',
  String? actionLabel,
  VoidCallback? onAction,
  String? dismissLabel,
  VoidCallback? onDismiss,
}) => Align(
  alignment: Alignment.topLeft,
  child: SizedBox(
    width: 340,
    child: DoxoraBanner(
      title: title,
      message: message,
      actionLabel: actionLabel,
      onAction: onAction,
      dismissLabel: dismissLabel,
      onDismiss: onDismiss,
    ),
  ),
);

double _opacity(WidgetTester tester) => tester
    .widget<Opacity>(
      find
          .ancestor(
            of: find.byType(DecoratedBox),
            matching: find.byType(Opacity),
          )
          .first,
    )
    .opacity;

double _rise(WidgetTester tester) => tester
    .widget<Transform>(
      find
          .ancestor(
            of: find.byType(DecoratedBox),
            matching: find.byType(Transform),
          )
          .first,
    )
    .transform
    .getTranslation()
    .y;

bool _hasFlag(SemanticsNode? node, SemanticsFlag flag) {
  while (node != null) {
    // ignore: deprecated_member_use
    if (node.getSemanticsData().hasFlag(flag)) return true;
    node = node.parent;
  }
  return false;
}

void main() {
  for (final mode in Brightness.values) {
    final colors = colorsOf(mode);
    group('the bar (${mode.name})', () {
      testWidgets('is the light red container with 12 dp corners', (
        tester,
      ) async {
        final shot = await shoot(
          tester,
          _banner(onDismiss: () {}, dismissLabel: 'Close'),
          mode: mode,
          width: 340,
        );
        final bar = shot.boundsOf(colors.errorContainer, tolerance: 2)!;
        expect(bar.width, closeTo(340, 0.6));
        expect(bar.left, closeTo(0, 0.6));
        // The corner is rounded.
        expect(
          shot.colorAt(bar.left + 0.5, bar.top + 0.5),
          isNot(colors.errorContainer),
        );
        expect(
          shot.colorAt(bar.left + DoxoraRadius.sm, bar.top + 0.5),
          colors.errorContainer,
        );
      });

      testWidgets(
        'has the red alert, and text in the colour made for the container',
        (tester) async {
          final shot = await shoot(tester, _banner(), mode: mode, width: 340);
          expect(shot.has(colors.errorSolid, tolerance: 20), isTrue);
          expect(shot.has(colors.errorOnContainer, tolerance: 40), isTrue);
        },
      );
    });
  }

  group('the content', () {
    testWidgets('the alert at the start, the texts beside it', (tester) async {
      await pumpThemed(tester, _banner(), width: 340);
      final title = tester.getRect(find.text('Can\'t open the PDF'));
      final message = tester.getRect(
        find.text('It is protected with a password.'),
      );
      expect(
        title.left,
        closeTo(DoxoraSpacing.s3 + DoxoraSizes.iconSmall + DoxoraSpacing.s2, 1),
      );
      expect(message.left, title.left);
      expect(message.top, greaterThanOrEqualTo(title.bottom - 1));
    });

    testWidgets('a title alone is enough', (tester) async {
      await pumpThemed(tester, _banner(message: null), width: 340);
      expect(tester.takeException(), isNull);
    });

    testWidgets('long texts wrap and do not overflow, large text too', (
      tester,
    ) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2.0;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await pumpThemed(
        tester,
        _banner(
          title: 'Can\'t open the PDF of the rental contract ' * 4,
          message: 'It is protected with a password. ' * 8,
          actionLabel: 'Enter the password',
          onAction: () {},
          dismissLabel: 'Close',
          onDismiss: () {},
        ),
        width: 340,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('empty texts do not fail', (tester) async {
      await pumpThemed(tester, _banner(title: '', message: ''), width: 340);
      expect(tester.takeException(), isNull);
    });
  });

  group('the action and the close button', () {
    testWidgets('each is called once, and only when it is there', (
      tester,
    ) async {
      var acted = 0, closed = 0;
      await pumpThemed(tester, _banner(), width: 340);
      expect(find.byType(TextButton), findsNothing);
      expect(find.byType(DoxoraIconButton), findsNothing);
      await pumpThemed(
        tester,
        _banner(
          actionLabel: 'Try again',
          onAction: () => acted++,
          dismissLabel: 'Close',
          onDismiss: () => closed++,
        ),
        width: 340,
      );
      await tester.tap(find.text('Try again'));
      await tester.tap(find.byType(DoxoraIconButton));
      expect(acted, 1);
      expect(closed, 1);
    });

    testWidgets('the close button is a 48 dp target at the end', (
      tester,
    ) async {
      await pumpThemed(
        tester,
        _banner(dismissLabel: 'Close', onDismiss: () {}),
        width: 340,
      );
      final close = tester.getRect(find.byType(DoxoraIconButton));
      expect(close.width, greaterThanOrEqualTo(DoxoraSizes.touchTarget));
      expect(close.height, greaterThanOrEqualTo(DoxoraSizes.touchTarget));
      expect(close.right, closeTo(340 - DoxoraSpacing.s1, 1.5));
    });

    testWidgets('the action is a 48 dp target', (tester) async {
      await pumpThemed(
        tester,
        _banner(actionLabel: 'Try again', onAction: () {}),
        width: 340,
      );
      expect(
        tester.getSize(find.byType(TextButton)).height,
        greaterThanOrEqualTo(DoxoraSizes.touchTarget),
      );
    });

    test('each needs both its label and its callback', () {
      expect(
        () => DoxoraBanner(title: 't', actionLabel: 'a'),
        throwsAssertionError,
      );
      expect(
        () => DoxoraBanner(title: 't', onDismiss: () {}),
        throwsAssertionError,
      );
    });
  });

  group('how it arrives', () {
    testWidgets('slides down 12 dp while fading in, over the base duration', (
      tester,
    ) async {
      await tester.pumpWidget(themed(_banner(), width: 340));
      expect(_opacity(tester), 0);
      expect(_rise(tester), closeTo(-DoxoraMotionDistance.bannerSlide, 0.01));
      await tester.pump(const Duration(milliseconds: 40));
      expect(_opacity(tester), inExclusiveRange(0, 1));
      expect(
        _rise(tester),
        inExclusiveRange(-DoxoraMotionDistance.bannerSlide, 0),
      );
      await tester.pump(const Duration(milliseconds: 200));
      expect(_opacity(tester), 1);
      expect(_rise(tester), 0);
    });

    testWidgets('the icon settles from 80% to 100%', (tester) async {
      await tester.pumpWidget(themed(_banner(), width: 340));
      // The icon is the first thing in the row, inside its own scale.
      final iconScale = tester
          .widgetList<Transform>(find.byType(Transform))
          .where(
            (t) => t.transform.entry(0, 1) == 0 && t.transform.entry(1, 0) == 0,
          )
          .map((t) => t.transform.entry(0, 0))
          .where((s) => s > 0.5 && s < 1)
          .toList();
      expect(iconScale, isNotEmpty);
      expect(
        iconScale.first,
        closeTo(DoxoraMotionDistance.bannerIconFrom, 0.01),
      );
      await tester.pump(const Duration(milliseconds: 300));
      expect(
        tester
            .widgetList<Transform>(find.byType(Transform))
            .where(
              (t) =>
                  t.transform.entry(0, 1) == 0 && t.transform.entry(1, 0) == 0,
            )
            .map((t) => t.transform.entry(0, 0))
            .where((s) => s > 0.5 && s < 1),
        isEmpty,
      );
    });

    testWidgets('with reduced motion it is there at once, in place', (
      tester,
    ) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await tester.pumpWidget(themed(_banner(), width: 340));
      await tester.pump();
      expect(_opacity(tester), 1);
      expect(_rise(tester), 0);
    });

    testWidgets('it stays until it is dismissed: it never leaves by itself', (
      tester,
    ) async {
      await pumpThemed(tester, _banner(), width: 340);
      await tester.pump(const Duration(minutes: 5));
      expect(find.text('Can\'t open the PDF'), findsOneWidget);
      expect(_opacity(tester), 1);
    });
  });

  group('right to left, in three languages', () {
    const words = {
      'en': ('Can\'t open the PDF', 'Close'),
      'tr': ('PDF açılamıyor', 'Kapat'),
      'ar': ('تعذّر فتح ملف PDF', 'إغلاق'),
    };
    for (final entry in words.entries) {
      testWidgets(
        '${entry.key}: the alert and the texts at the start, Close at the end',
        (tester) async {
          await pumpThemed(
            tester,
            _banner(
              title: entry.value.$1,
              dismissLabel: entry.value.$2,
              onDismiss: () {},
            ),
            locale: Locale(entry.key),
            width: 340,
          );
          final title = tester.getRect(find.text(entry.value.$1));
          final close = tester.getRect(find.byType(DoxoraIconButton));
          if (entry.key == 'ar') {
            expect(
              title.right,
              greaterThan(
                340 -
                    DoxoraSpacing.s3 -
                    DoxoraSizes.iconSmall -
                    DoxoraSpacing.s2 -
                    6,
              ),
            );
            expect(close.center.dx, lessThan(50));
          } else {
            expect(
              title.left,
              greaterThan(DoxoraSpacing.s3 + DoxoraSizes.iconSmall),
            );
            expect(close.center.dx, greaterThan(290));
          }
        },
      );
    }
  });

  group('for a screen reader', () {
    testWidgets(
      'the texts are announced when the banner appears; the buttons are named',
      (tester) async {
        final handle = tester.ensureSemantics();
        await pumpThemed(
          tester,
          _banner(
            actionLabel: 'Try again',
            onAction: () {},
            dismissLabel: 'Close the message',
            onDismiss: () {},
          ),
          width: 340,
        );
        await tester.pump(const Duration(milliseconds: 300));
        expect(
          _hasFlag(
            tester.getSemantics(find.text('Can\'t open the PDF')),
            SemanticsFlag.isLiveRegion,
          ),
          isTrue,
        );
        expect(
          tester.getSemantics(find.text('Try again')),
          isSemantics(
            label: 'Try again',
            isButton: true,
            hasTapAction: true,
            isEnabled: true,
            hasEnabledState: true,
            isFocusable: true,
            hasFocusAction: true,
          ),
        );
        // The title and the sentence are one thing to read.
        final said = tester.getSemantics(find.text("Can't open the PDF")).label;
        expect(said, contains("Can't open the PDF"));
        expect(said, contains('It is protected with a password.'));
        expect(
          tester.getSemantics(find.byType(IconButton)),
          matchesSemantics(
            tooltip: 'Close the message',
            isButton: true,
            isEnabled: true,
            hasEnabledState: true,
            isFocusable: true,
            hasTapAction: true,
            hasFocusAction: true,
          ),
        );
        handle.dispose();
      },
    );
  });
}
