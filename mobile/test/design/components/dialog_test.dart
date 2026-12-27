// DoxoraDialog and showDoxoraDeleteDialog (P2-T8c): the surface, the two
// buttons, the three ways to cancel, the safe first focus, light and dark,
// three languages, large text, long text, a screen reader, reduced motion.
import 'package:document_app/core/design/components/doxora_dialog.dart';
import 'package:document_app/core/design/tokens.g.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'harness.dart';
import 'overlay_harness.dart';

class _Probe {
  final results = <bool>[];

  Widget launch({
    String title = 'Delete for good?',
    String message = 'The document and its pages are removed from this phone.',
    String confirm = 'Delete',
    String cancel = 'Cancel',
  }) => launcher((context) {
    showDoxoraDeleteDialog(
      context,
      title: title,
      message: message,
      confirmLabel: confirm,
      cancelLabel: cancel,
    ).then(results.add);
  });
}

/// The surface of the dialog (the widget itself spans the screen, because it
/// is a Dialog): the nearest box around the title.
Rect _surface(WidgetTester tester, [String title = 'Delete for good?']) =>
    tester.getRect(
      find
          .ancestor(of: find.text(title), matching: find.byType(DecoratedBox))
          .first,
    );

DoxoraColorSet _colors(Brightness mode) =>
    mode == Brightness.dark ? DoxoraColors.dark : DoxoraColors.light;

void main() {
  for (final mode in Brightness.values) {
    group('the dialog (${mode.name})', () {
      testWidgets(
        'is a surface of 20 dp corners, at most 360 dp wide, in the middle',
        (tester) async {
          final colors = _colors(mode);
          final key = await pumpScreen(tester, _Probe().launch(), mode: mode);
          await open(tester);
          final box = _surface(tester);
          expect(box.width, lessThanOrEqualTo(DoxoraSizes.overlayMaxWidth));
          expect(box.center.dx, closeTo(180, 1));
          expect(box.center.dy, closeTo(400, 40));
          final shot = await screenshot(tester, key);
          // The surface colour fills the dialog; the corner is rounded (the
          // scrim shows in the very corner).
          expect(shot.colorAt(box.left + 6, box.center.dy), colors.bgSurface);
          expect(
            shot.colorAt(box.left + 1, box.top + 1),
            isNot(colors.bgSurface),
          );
          expect(
            shot.colorAt(box.left + DoxoraRadius.lg, box.top + 1),
            colors.bgSurface,
          );
        },
      );

      testWidgets('dims the screen behind it with the overlay scrim', (
        tester,
      ) async {
        final colors = _colors(mode);
        final key = await pumpScreen(tester, _Probe().launch(), mode: mode);
        final before = await screenshot(tester, key);
        await open(tester);
        final after = await screenshot(tester, key);
        final corner = Color.alphaBlend(
          colors.overlayScrim,
          before.colorAt(350, 790),
        );
        final seen = after.colorAt(350, 790);
        expect((seen.r - corner.r).abs(), lessThan(0.01));
        expect((seen.g - corner.g).abs(), lessThan(0.01));
        expect((seen.b - corner.b).abs(), lessThan(0.01));
      });

      testWidgets(
        'casts the modal shadow, and has Delete in the error colour',
        (tester) async {
          final colors = _colors(mode);
          final key = await pumpScreen(tester, _Probe().launch(), mode: mode);
          await open(tester);
          final box = _surface(tester);
          final shot = await screenshot(tester, key);
          // Just under the dialog is darker than the scrim further out.
          final near = shot.colorAt(box.center.dx, box.bottom + 3);
          final far = shot.colorAt(box.center.dx, box.bottom + 120);
          expect(near.r + near.g + near.b, lessThan(far.r + far.g + far.b));
          final delete = tester.getRect(
            find.widgetWithText(FilledButton, 'Delete'),
          );
          expect(
            shot.colorAt(delete.left + 6, delete.center.dy),
            colors.errorSolid,
          );
          expect(delete.height, greaterThanOrEqualTo(DoxoraSizes.button));
        },
      );
    });
  }

  group('the way out', () {
    testWidgets('Delete completes with true, and only Delete', (tester) async {
      final probe = _Probe();
      await pumpScreen(tester, probe.launch());
      await open(tester);
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(probe.results, [true]);
      expect(find.byType(DoxoraDialog), findsNothing);
    });

    testWidgets('Cancel completes with false', (tester) async {
      final probe = _Probe();
      await pumpScreen(tester, probe.launch());
      await open(tester);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(probe.results, [false]);
    });

    testWidgets('a tap outside completes with false', (tester) async {
      final probe = _Probe();
      await pumpScreen(tester, probe.launch());
      await open(tester);
      await tester.tapAt(const Offset(8, 790));
      await tester.pumpAndSettle();
      expect(probe.results, [false]);
      expect(find.byType(DoxoraDialog), findsNothing);
    });

    testWidgets('the back gesture completes with false', (tester) async {
      final probe = _Probe();
      await pumpScreen(tester, probe.launch());
      await open(tester);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(probe.results, [false]);
    });

    testWidgets('a tap inside the dialog does not close it', (tester) async {
      final probe = _Probe();
      await pumpScreen(tester, probe.launch());
      await open(tester);
      await tester.tap(find.text('Delete for good?'));
      await tester.pumpAndSettle();
      expect(find.byType(DoxoraDialog), findsOneWidget);
      expect(probe.results, isEmpty);
    });

    testWidgets('Cancel has the focus first, so Enter does not delete', (
      tester,
    ) async {
      final probe = _Probe();
      await pumpScreen(tester, probe.launch());
      await open(tester);
      expect(
        Focus.of(tester.element(find.text('Cancel'))).hasPrimaryFocus,
        isTrue,
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(probe.results, [false]);
    });

    testWidgets('a dialog that is not destructive confirms in Petrol', (
      tester,
    ) async {
      final key = GlobalKey();
      phone(tester);
      await tester.pumpWidget(
        RepaintBoundary(
          key: key,
          child: themed(
            DoxoraDialog(
              title: 'Title',
              message: 'Message',
              confirmLabel: 'Go',
              cancelLabel: 'No',
              destructive: false,
              onConfirm: () {},
              onCancel: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final go = tester.getRect(find.widgetWithText(FilledButton, 'Go'));
      final shot = await screenshot(tester, key);
      expect(
        shot.colorAt(go.left + 6, go.center.dy),
        DoxoraColors.light.brandPrimary,
      );
    });
  });

  group('the words', () {
    testWidgets(
      'a long message scrolls inside and keeps the buttons on screen',
      (tester) async {
        final probe = _Probe();
        await pumpScreen(
          tester,
          probe.launch(
            message: 'The document and its pages are removed. ' * 80,
          ),
        );
        await open(tester);
        expect(tester.takeException(), isNull);
        final box = _surface(tester);
        expect(box.top, greaterThanOrEqualTo(DoxoraSizes.gutter - 1));
        expect(box.bottom, lessThanOrEqualTo(800 - DoxoraSizes.gutter + 1));
        expect(
          tester.getRect(find.text('Delete')).bottom,
          lessThan(box.bottom),
        );
        final scroll = tester.state<ScrollableState>(
          find.byType(Scrollable).last,
        );
        expect(scroll.position.maxScrollExtent, greaterThan(0));
      },
    );

    testWidgets('large text wraps the buttons and does not overflow', (
      tester,
    ) async {
      final probe = _Probe();
      await pumpScreen(tester, probe.launch());
      tester.platformDispatcher.textScaleFactorTestValue = 2.0;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpAndSettle();
      await open(tester);
      expect(tester.takeException(), isNull);
      final box = _surface(tester);
      for (final label in ['Cancel', 'Delete']) {
        final r = tester.getRect(find.text(label));
        expect(r.left, greaterThanOrEqualTo(box.left));
        expect(r.right, lessThanOrEqualTo(box.right));
      }
    });

    testWidgets('empty texts and a very long title do not fail', (
      tester,
    ) async {
      final probe = _Probe();
      await pumpScreen(tester, probe.launch(title: '', message: ''));
      await open(tester);
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      await tester.pumpWidget(const SizedBox());
      await pumpScreen(tester, probe.launch(title: 'Delete for good? ' * 30));
      await open(tester);
      expect(tester.takeException(), isNull);
    });
  });

  group('right to left, in three languages', () {
    const words = {
      'en': ('Delete for good?', 'Delete', 'Cancel'),
      'tr': ('Kalıcı olarak silinsin mi?', 'Sil', 'Vazgeç'),
      'ar': ('حذف نهائي؟', 'حذف', 'إلغاء'),
    };
    for (final entry in words.entries) {
      final code = entry.key;
      final rtl = code == 'ar';
      final (title, confirm, cancel) = entry.value;
      testWidgets('$code: the title at the start, the buttons at the end', (
        tester,
      ) async {
        final probe = _Probe();
        await pumpScreen(
          tester,
          probe.launch(title: title, confirm: confirm, cancel: cancel),
          locale: Locale(code),
        );
        await open(tester);
        final box = _surface(tester, title);
        final heading = tester.getRect(find.text(title));
        final deleteBox = tester.getRect(
          find.widgetWithText(FilledButton, confirm),
        );
        final cancelBox = tester.getRect(
          find.widgetWithText(TextButton, cancel),
        );
        if (rtl) {
          expect(heading.right, closeTo(box.right - DoxoraSpacing.s6, 1));
          // The buttons are at the left end, Cancel to the right of Delete.
          expect(deleteBox.center.dx, lessThan(cancelBox.center.dx));
          expect(deleteBox.left, closeTo(box.left + DoxoraSpacing.s6, 1));
        } else {
          expect(heading.left, closeTo(box.left + DoxoraSpacing.s6, 1));
          expect(cancelBox.center.dx, lessThan(deleteBox.center.dx));
          expect(deleteBox.right, closeTo(box.right - DoxoraSpacing.s6, 1));
        }
        await tester.tap(find.text(confirm));
        await tester.pumpAndSettle();
        expect(probe.results, [true]);
      });
    }
  });

  group('a screen reader', () {
    testWidgets('hears the dialog named by its title, a heading, two buttons', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final probe = _Probe();
      await pumpScreen(tester, probe.launch());
      await open(tester);
      // Above the title there is a node that is the dialog's: it names the
      // route and takes the title as its label.
      SemanticsNode? node = tester.getSemantics(
        find.text('Delete for good?').last,
      );
      var named = false;
      while (node != null) {
        // ignore: deprecated_member_use
        if (node.getSemanticsData().hasFlag(SemanticsFlag.namesRoute)) {
          named = node.label == 'Delete for good?';
          break;
        }
        node = node.parent;
      }
      expect(named, isTrue);
      expect(
        tester.getSemantics(find.text('Delete for good?').last),
        isSemantics(label: 'Delete for good?', isHeader: true),
      );
      for (final label in ['Cancel', 'Delete']) {
        expect(
          tester.getSemantics(find.text(label)),
          isSemantics(
            label: label,
            isButton: true,
            hasTapAction: true,
            isEnabled: true,
            hasEnabledState: true,
            isFocusable: true,
            hasFocusAction: true,
          ),
          reason: label,
        );
      }
      handle.dispose();
    });
  });

  group('motion', () {
    double opacity(WidgetTester tester) => tester
        .widget<FadeTransition>(
          find
              .ancestor(
                of: find.byType(DoxoraDialog),
                matching: find.byType(FadeTransition),
              )
              .first,
        )
        .opacity
        .value;
    double scale(WidgetTester tester) => tester
        .widget<ScaleTransition>(
          find
              .ancestor(
                of: find.byType(DoxoraDialog),
                matching: find.byType(ScaleTransition),
              )
              .first,
        )
        .scale
        .value;

    testWidgets('fades in while growing from 92%', (tester) async {
      await pumpScreen(tester, _Probe().launch());
      await tester.tap(find.text('open'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 30));
      expect(opacity(tester), lessThan(1));
      expect(scale(tester), lessThan(1));
      expect(
        scale(tester),
        greaterThanOrEqualTo(DoxoraMotionDistance.dialogScaleFrom),
      );
      await tester.pumpAndSettle();
      expect(opacity(tester), 1);
      expect(scale(tester), 1);
    });

    testWidgets('with reduced motion it is there at once and does not scale', (
      tester,
    ) async {
      await pumpScreen(tester, _Probe().launch(), reduced: true);
      await tester.tap(find.text('open'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 30));
      expect(opacity(tester), 1);
      expect(
        find.ancestor(
          of: find.byType(DoxoraDialog),
          matching: find.byType(ScaleTransition),
        ),
        findsNothing,
      );
      await tester.pumpAndSettle();
    });
  });
}
