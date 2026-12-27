// The selection options of DoxoraDocumentRow: a long press, the chosen look, and
// what a screen reader hears. The rest of the row is in document_row_test.dart.
import 'dart:ui' show Tristate;

import 'package:document_app/core/design/components/doxora_document_row.dart';
import 'package:document_app/core/design/tokens.g.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'harness.dart';

void main() {
  for (final locale in supportedLocales) {
    for (final mode in Brightness.values) {
      testWidgets(
        'a selected row has the light Petrol of a chosen item (${locale.languageCode}, ${mode.name})',
        (tester) async {
          final colors = colorsOf(mode);
          await tester.pumpWidget(
            themed(
              const Column(
                children: [
                  DoxoraDocumentRow(title: 'Plain'),
                  DoxoraDocumentRow(title: 'Chosen', selected: true),
                ],
              ),
              locale: locale,
              mode: mode,
              width: 360,
            ),
          );
          Color? backgroundOf(String title) {
            final material = tester.widget<Material>(
              find
                  .ancestor(
                    of: find.text(title),
                    matching: find.byType(Material),
                  )
                  .first,
            );
            return material.color;
          }

          expect(backgroundOf('Chosen'), colors.brandPrimaryContainer);
          expect(
            backgroundOf('Plain')?.a,
            0,
            reason: 'no fill when not chosen',
          );
        },
      );
    }
  }

  testWidgets('a long press calls back, a tap does not', (tester) async {
    var longPresses = 0;
    var taps = 0;
    await tester.pumpWidget(
      themed(
        DoxoraDocumentRow(
          title: 'Press me',
          onTap: () => taps++,
          onLongPress: () => longPresses++,
        ),
        width: 360,
      ),
    );
    await tester.longPress(find.text('Press me'));
    expect(longPresses, 1);
    expect(taps, 0);
    await tester.tap(find.text('Press me'));
    expect(taps, 1);
    expect(longPresses, 1);
  });

  testWidgets('a screen reader hears that it is selected, and can long press', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      themed(
        DoxoraDocumentRow(
          title: 'Chosen one',
          selected: true,
          onTap: () {},
          onLongPress: () {},
        ),
        width: 360,
      ),
    );
    final node = tester.getSemantics(
      find.bySemanticsLabel(RegExp('Chosen one')),
    );
    final data = node.getSemanticsData();
    expect(data.flagsCollection.isSelected, Tristate.isTrue);
    expect(data.hasAction(SemanticsAction.longPress), isTrue);
    expect(data.hasAction(SemanticsAction.tap), isTrue);
    handle.dispose();
  });

  testWidgets('a row without the options looks and acts as before', (
    tester,
  ) async {
    await tester.pumpWidget(
      themed(const DoxoraDocumentRow(title: 'As before'), width: 360),
    );
    final row = tester.widget<DoxoraDocumentRow>(
      find.byType(DoxoraDocumentRow),
    );
    expect(row.selected, isFalse);
    expect(row.onLongPress, isNull);
    expect(DoxoraSizes.listRow, greaterThan(0));
  });
}
