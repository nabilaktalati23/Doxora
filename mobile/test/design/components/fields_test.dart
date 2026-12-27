// DoxoraTextField and DoxoraSearchField (P2-T8a): sizes, the outline and the
// ring on focus, the error state, typing, the clear button, right to left, and
// what a screen reader hears.
import 'package:document_app/core/design/components/doxora_search_field.dart';
import 'package:document_app/core/design/components/doxora_text_field.dart';
import 'package:document_app/core/design/icons/doxora_icon.dart';
import 'package:document_app/core/design/tokens.g.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'harness.dart';

const _field = ValueKey('field');

Widget _text({
  TextEditingController? controller,
  FocusNode? focusNode,
  String? error,
  bool enabled = true,
  ValueChanged<String>? onChanged,
}) => DoxoraTextField(
  key: _field,
  label: 'File name',
  hint: 'Contract',
  controller: controller,
  focusNode: focusNode,
  errorText: error,
  enabled: enabled,
  onChanged: onChanged,
);

Widget _search({
  TextEditingController? controller,
  FocusNode? focusNode,
  ValueChanged<String>? onChanged,
  VoidCallback? onCleared,
}) => DoxoraSearchField(
  key: _field,
  hint: 'Search names and document text',
  clearLabel: 'Clear',
  controller: controller,
  focusNode: focusNode,
  onChanged: onChanged,
  onCleared: onCleared,
);

void main() {
  group('DoxoraTextField', () {
    for (final mode in Brightness.values) {
      final colors = colorsOf(mode);
      testWidgets(
        'a surface with a 1 dp outline, 2 dp Petrol when focused (${mode.name})',
        (tester) async {
          final node = FocusNode();
          addTearDown(node.dispose);
          final idle = await shoot(tester, _text(focusNode: node), mode: mode);
          final middle = idle.dpHeight / 2;
          // The outline is on the edge: its colour is the strong border.
          expect(idle.colorAt(0.2, middle), colors.borderStrong);
          expect(
            idle.colorAt(DoxoraSizes.outlineWidth + 0.6, middle),
            colors.bgSurface,
          );
          node.requestFocus();
          await tester.pumpAndSettle();
          final focused = await reshoot(tester);
          expect(focused.colorAt(0.2, middle), colors.brandPrimary);
          expect(
            focused.colorAt(DoxoraSizes.focusRing - 0.2, middle),
            colors.brandPrimary,
          );
          expect(
            focused.colorAt(DoxoraSizes.focusRing + 0.6, middle),
            colors.bgSurface,
          );
        },
      );
    }

    testWidgets('focus does not move or resize anything', (tester) async {
      final node = FocusNode();
      addTearDown(node.dispose);
      await pumpThemed(tester, _text(focusNode: node), width: 360);
      final before = tester.getRect(find.byKey(_field));
      final textBefore = tester.getRect(find.text('Contract'));
      node.requestFocus();
      await tester.pumpAndSettle();
      expect(tester.getRect(find.byKey(_field)), before);
      expect(tester.getRect(find.text('Contract')), textBefore);
    });

    testWidgets('the label is above the text, the corners are medium', (
      tester,
    ) async {
      await pumpThemed(tester, _text(), width: 360);
      final label = tester.getRect(find.text('File name'));
      final hint = tester.getRect(find.text('Contract'));
      expect(label.bottom, lessThanOrEqualTo(hint.top));
      expect(label.left, hint.left);
      final colors = colorsOf(Brightness.light);
      final shot = await shoot(tester, _text());
      expect(shot.colorAt(0.5, 0.5), colors.bgCanvas);
      expect(shot.colorAt(DoxoraRadius.md, 2.5), colors.bgSurface);
    });

    testWidgets('an error draws the ring and message in the error colour', (
      tester,
    ) async {
      final colors = colorsOf(Brightness.light);
      final shot = await shoot(tester, _text(error: 'Name is required'));
      expect(find.text('Name is required'), findsOneWidget);
      expect(shot.colorAt(0.2, 30), colors.errorSolid);
    });

    testWidgets('typing reaches the controller and the callback', (
      tester,
    ) async {
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      final seen = <String>[];
      await pumpThemed(
        tester,
        _text(controller: controller, onChanged: seen.add),
        width: 360,
      );
      await tester.enterText(find.byType(TextField), 'Invoice');
      expect(controller.text, 'Invoice');
      expect(seen, ['Invoice']);
    });

    testWidgets('a tap on the label area focuses the field', (tester) async {
      final node = FocusNode();
      addTearDown(node.dispose);
      await pumpThemed(tester, _text(focusNode: node), width: 360);
      await tester.tap(find.text('File name'));
      await tester.pump();
      expect(node.hasFocus, isTrue);
    });

    testWidgets('a disabled field takes no focus and no text', (tester) async {
      await pumpThemed(tester, _text(enabled: false), width: 360);
      await tester.tap(find.text('File name'), warnIfMissed: false);
      await tester.pump();
      expect(tester.widget<TextField>(find.byType(TextField)).enabled, isFalse);
    });

    testWidgets('in right to left the label and the text start on the right', (
      tester,
    ) async {
      await pumpThemed(tester, _text(), locale: const Locale('ar'), width: 360);
      final field = tester.getRect(find.byKey(_field));
      final label = tester.getRect(find.text('File name'));
      expect(field.right - label.right, closeTo(DoxoraSpacing.s4, 1));
    });

    testWidgets('a screen reader hears a text field with its label', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpThemed(tester, _text(), width: 360);
      expect(
        tester.getSemantics(find.byType(TextField)),
        isSemantics(
          label: 'File name\nContract',
          isTextField: true,
          hasEnabledState: true,
          isEnabled: true,
        ),
      );
      handle.dispose();
    });
  });

  group('DoxoraSearchField', () {
    testWidgets('52 dp tall, the search icon at 22 dp before the hint', (
      tester,
    ) async {
      await pumpThemed(tester, _search(), width: 360);
      expect(tester.getSize(find.byKey(_field)).height, DoxoraSizes.field);
      final icon = tester.getRect(find.byType(DoxoraIcon));
      expect(icon.width, DoxoraSizes.searchIcon);
      expect(icon.left, closeTo(DoxoraSpacing.s4, 0.5));
      expect(
        tester.getRect(find.text('Search names and document text')).left,
        greaterThan(icon.right),
      );
    });

    for (final mode in Brightness.values) {
      final colors = colorsOf(mode);
      testWidgets(
        'a 1 dp outline that becomes a 2 dp Petrol ring (${mode.name})',
        (tester) async {
          final node = FocusNode();
          addTearDown(node.dispose);
          final idle = await shoot(
            tester,
            _search(focusNode: node),
            mode: mode,
          );
          expect(idle.colorAt(0.2, DoxoraSizes.field / 2), colors.borderStrong);
          node.requestFocus();
          await tester.pumpAndSettle();
          final focused = await reshoot(tester);
          expect(
            focused.colorAt(0.2, DoxoraSizes.field / 2),
            colors.brandPrimary,
          );
          expect(
            focused.colorAt(DoxoraSizes.focusRing + 0.6, DoxoraSizes.field / 2),
            colors.bgSurface,
          );
        },
      );
    }

    testWidgets('the clear button appears with text, empties it, and says so', (
      tester,
    ) async {
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      final changes = <String>[];
      var cleared = 0;
      await pumpThemed(
        tester,
        _search(
          controller: controller,
          onChanged: changes.add,
          onCleared: () => cleared++,
        ),
        width: 360,
      );
      expect(find.byType(InkResponse), findsNothing);
      await tester.enterText(find.byType(TextField), 'invoice');
      await tester.pump();
      expect(find.byType(InkResponse), findsOneWidget);
      expect(
        tester.getSize(find.byType(InkResponse)),
        const Size.square(DoxoraSizes.touchTarget),
      );
      await tester.tap(find.byType(InkResponse));
      await tester.pump();
      expect(controller.text, isEmpty);
      expect(changes, ['invoice', '']);
      expect(cleared, 1);
      expect(find.byType(InkResponse), findsNothing);
    });

    testWidgets('the clear button is a 28 dp circle holding a 16 dp cross', (
      tester,
    ) async {
      final colors = colorsOf(Brightness.light);
      final controller = TextEditingController(text: 'invoice');
      addTearDown(controller.dispose);
      final shot = await shoot(tester, _search(controller: controller));
      final circle = shot.boundsOf(
        colors.bgSurfaceAlt,
        tolerance: 0,
        within: Rect.fromLTWH(
          shot.dpWidth - DoxoraSizes.touchTarget - 4,
          0,
          DoxoraSizes.touchTarget,
          shot.dpHeight,
        ),
      )!;
      // Tolerance 0 leaves out the anti-aliased rim: a little under 28.
      expect(circle.width, closeTo(DoxoraSizes.searchClear, 1));
      expect(circle.height, closeTo(DoxoraSizes.searchClear, 1));
      await pumpThemed(tester, _search(controller: controller), width: 360);
      expect(
        tester.getSize(find.byType(DoxoraIcon).last).width,
        DoxoraSizes.clearIcon,
      );
    });

    testWidgets(
      'in right to left the icon is on the right, the clear on the left',
      (tester) async {
        final controller = TextEditingController(text: 'فاتورة');
        addTearDown(controller.dispose);
        await pumpThemed(
          tester,
          _search(controller: controller),
          locale: const Locale('ar'),
          width: 360,
        );
        final icon = tester.getCenter(find.byType(DoxoraIcon).first).dx;
        final clear = tester.getCenter(find.byType(InkResponse)).dx;
        expect(icon, greaterThan(180));
        expect(clear, lessThan(180));
      },
    );

    testWidgets('a screen reader hears a search field and a clear button', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final controller = TextEditingController(text: 'invoice');
      addTearDown(controller.dispose);
      await pumpThemed(tester, _search(controller: controller), width: 360);
      expect(
        tester.getSemantics(find.byType(InkResponse)),
        isSemantics(label: 'Clear', isButton: true, hasTapAction: true),
      );
      expect(find.bySemanticsLabel('Clear'), findsOneWidget);
      handle.dispose();
    });
  });
}
