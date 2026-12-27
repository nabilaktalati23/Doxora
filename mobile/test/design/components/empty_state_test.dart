// DoxoraEmptyState and DoxoraErrorState (P2-T8d): the disc, the texts, the
// action, the centring, short screens and large text, light and dark, three
// languages, a screen reader.
import 'package:document_app/core/design/components/doxora_empty_state.dart';
import 'package:document_app/core/design/icons/doxora_icon.dart';
import 'package:document_app/core/design/icons/icons.g.dart';
import 'package:document_app/core/design/tokens.g.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'harness.dart';

Widget _empty({
  String title = 'No documents yet',
  String? message = 'Scan a page or open a PDF and it will be here.',
  String? actionLabel = 'Scan a document',
  VoidCallback? onAction,
}) => DoxoraEmptyState(
  icon: DoxoraIcons.folder,
  title: title,
  message: message,
  actionLabel: actionLabel,
  onAction: actionLabel == null ? null : (onAction ?? () {}),
);

Widget _error({
  String title = 'Could not load your files',
  String? message = 'Check the storage of the phone and try again.',
  String? actionLabel = 'Try again',
  VoidCallback? onAction,
}) => DoxoraErrorState(
  title: title,
  message: message,
  actionLabel: actionLabel,
  onAction: actionLabel == null ? null : (onAction ?? () {}),
);

/// A screen-sized area for the state to fill.
Widget _screen(Widget child, {double height = 600}) => Align(
  alignment: Alignment.topLeft,
  child: SizedBox(width: 360, height: height, child: child),
);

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
    group('the disc (${mode.name})', () {
      testWidgets('empty: 72 dp, light Petrol, with its icon', (tester) async {
        final shot = await shoot(tester, _screen(_empty()), mode: mode);
        final disc = shot.boundsOf(colors.brandPrimaryContainer, tolerance: 2)!;
        expect(disc.width, closeTo(DoxoraSizes.stateIconTile, 0.6));
        expect(disc.height, closeTo(DoxoraSizes.stateIconTile, 0.6));
        expect(disc.center.dx, closeTo(180, 1));
        expect(shot.has(colors.brandOnPrimaryContainer, tolerance: 30), isTrue);
        // A circle: the corner of its box is not the disc.
        expect(
          shot.colorAt(disc.left + 1.5, disc.top + 1.5),
          isNot(colors.brandPrimaryContainer),
        );
      });

      testWidgets('error: 72 dp, light red, with the red alert', (
        tester,
      ) async {
        final shot = await shoot(tester, _screen(_error()), mode: mode);
        final disc = shot.boundsOf(colors.errorContainer, tolerance: 2)!;
        expect(disc.width, closeTo(DoxoraSizes.stateIconTile, 1.2));
        expect(disc.center.dx, closeTo(180, 1));
        expect(shot.has(colors.errorSolid, tolerance: 30), isTrue);
        expect(shot.has(colors.brandPrimaryContainer, tolerance: 2), isFalse);
      });
    });
  }

  group('the layout', () {
    testWidgets('is centred, texts and action on the middle line', (
      tester,
    ) async {
      await pumpThemed(tester, _screen(_empty()));
      for (final finder in [
        find.text('No documents yet'),
        find.text('Scan a document'),
        find.byType(DoxoraIcon),
      ]) {
        expect(tester.getRect(finder).center.dx, closeTo(180, 1));
      }
      final title = tester.widget<Text>(find.text('No documents yet'));
      expect(title.textAlign, TextAlign.center);
    });

    testWidgets(
      'sits in the middle of the height, the same room above and below',
      (tester) async {
        await pumpThemed(tester, _screen(_empty()));
        // The state fades up as it arrives; it is measured once it is at rest.
        await tester.pump(const Duration(seconds: 1));
        final disc =
            tester.getRect(find.byType(DoxoraIcon)).center.dy -
            DoxoraSizes.stateIconTile / 2;
        final end = tester.getRect(find.byType(FilledButton)).bottom;
        expect(disc, closeTo(600 - end, 1));
      },
    );

    testWidgets('is at most 360 dp wide, so a long text wraps', (tester) async {
      tester.view
        ..physicalSize = const Size(2400, 1800)
        ..devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await pumpThemed(
        tester,
        Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: 800,
            height: 600,
            child: _empty(message: 'Scan a page or open a PDF. ' * 12),
          ),
        ),
      );
      expect(
        tester.getSize(find.textContaining('Scan a page')).width,
        lessThanOrEqualTo(DoxoraSizes.overlayMaxWidth),
      );
    });

    testWidgets('no message and no action leaves the icon and the title', (
      tester,
    ) async {
      await pumpThemed(
        tester,
        _screen(_empty(message: null, actionLabel: null)),
      );
      expect(find.byType(FilledButton), findsNothing);
      expect(find.text('No documents yet'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('in a list, with no height to fill, it is just its content', (
      tester,
    ) async {
      await pumpThemed(
        tester,
        SizedBox(
          width: 360,
          height: 700,
          child: ListView(children: [_empty(), const Text('after')]),
        ),
      );
      expect(tester.takeException(), isNull);
      expect(find.text('after'), findsOneWidget);
    });

    testWidgets('on a short screen it scrolls to its action', (tester) async {
      await pumpThemed(tester, _screen(_empty(), height: 200));
      expect(tester.takeException(), isNull);
      final scroll = tester.state<ScrollableState>(find.byType(Scrollable));
      expect(scroll.position.maxScrollExtent, greaterThan(0));
      await tester.scrollUntilVisible(find.text('Scan a document'), 100);
      expect(find.text('Scan a document'), findsOneWidget);
    });

    testWidgets('with large text it does not overflow', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2.0;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await pumpThemed(tester, _screen(_error(), height: 640));
      expect(tester.takeException(), isNull);
    });

    testWidgets('empty texts do not fail', (tester) async {
      await pumpThemed(tester, _screen(_empty(title: '', message: '')));
      expect(tester.takeException(), isNull);
    });
  });

  group('the action', () {
    testWidgets('is called once, in both states', (tester) async {
      var empty = 0, error = 0;
      await pumpThemed(tester, _screen(_empty(onAction: () => empty++)));
      await tester.tap(find.text('Scan a document'));
      expect(empty, 1);
      await pumpThemed(tester, _screen(_error(onAction: () => error++)));
      await tester.tap(find.text('Try again'));
      expect(error, 1);
    });

    test('needs both its label and its callback', () {
      expect(
        () => DoxoraEmptyState(
          icon: DoxoraIcons.folder,
          title: 't',
          actionLabel: 'a',
        ),
        throwsAssertionError,
      );
      expect(
        () => DoxoraErrorState(title: 't', onAction: () {}),
        throwsAssertionError,
      );
    });

    testWidgets('is the 48 dp button of the system', (tester) async {
      await pumpThemed(tester, _screen(_empty()));
      expect(
        tester.getSize(find.byType(FilledButton)).height,
        greaterThanOrEqualTo(DoxoraSizes.button),
      );
    });
  });

  group('right to left, in three languages', () {
    const words = {
      'en': ('No documents yet', 'Scan a document'),
      'tr': ('Henüz belge yok', 'Belge tara'),
      'ar': ('لا توجد مستندات بعد', 'امسح مستنداً'),
    };
    for (final entry in words.entries) {
      testWidgets('${entry.key}: everything is on the middle line', (
        tester,
      ) async {
        await pumpThemed(
          tester,
          _screen(_empty(title: entry.value.$1, actionLabel: entry.value.$2)),
          locale: Locale(entry.key),
        );
        expect(tester.takeException(), isNull);
        for (final finder in [
          find.text(entry.value.$1),
          find.text(entry.value.$2),
          find.byType(DoxoraIcon),
        ]) {
          expect(tester.getRect(finder).center.dx, closeTo(180, 1));
        }
      });
    }
  });

  group('the error state', () {
    testWidgets('uses the alert icon unless told another', (tester) async {
      await pumpThemed(tester, _screen(_error()));
      expect(
        tester.widget<DoxoraIcon>(find.byType(DoxoraIcon)).icon,
        DoxoraIcons.alert,
      );
      await pumpThemed(
        tester,
        _screen(DoxoraErrorState(title: 't', icon: DoxoraIcons.lock)),
      );
      expect(
        tester.widget<DoxoraIcon>(find.byType(DoxoraIcon)).icon,
        DoxoraIcons.lock,
      );
    });
  });

  group('for a screen reader', () {
    testWidgets(
      'the title is a heading, the icon is not read, the action is a button',
      (tester) async {
        final handle = tester.ensureSemantics();
        await pumpThemed(tester, _screen(_empty()));
        expect(
          tester.getSemantics(find.text('No documents yet')),
          isSemantics(label: 'No documents yet', isHeader: true),
        );
        expect(
          tester.getSemantics(find.text('Scan a document')),
          isSemantics(
            label: 'Scan a document',
            isButton: true,
            hasTapAction: true,
            isEnabled: true,
            hasEnabledState: true,
            isFocusable: true,
            hasFocusAction: true,
          ),
        );
        handle.dispose();
      },
    );

    testWidgets(
      'an error is announced when it appears, an empty state is not',
      (tester) async {
        final handle = tester.ensureSemantics();
        await pumpThemed(tester, _screen(_error()));
        expect(
          _hasFlag(
            tester.getSemantics(find.text('Could not load your files')),
            SemanticsFlag.isLiveRegion,
          ),
          isTrue,
        );
        await pumpThemed(tester, _screen(_empty()));
        expect(
          _hasFlag(
            tester.getSemantics(find.text('No documents yet')),
            SemanticsFlag.isLiveRegion,
          ),
          isFalse,
        );
        handle.dispose();
      },
    );
  });
}
