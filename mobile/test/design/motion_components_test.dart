// The motion of the shared components: a bar or a line that opens and closes, the
// tick of a chosen row, the loading mark, the progress bar (with and without a
// known length), the arrival of an icon, and the pop of a document selected.
import 'package:document_app/core/design/components/doxora_progress.dart';
import 'package:document_app/core/design/components/doxora_spinner.dart';
import 'package:document_app/core/design/components/doxora_tick.dart';
import 'package:document_app/core/design/icons/doxora_icon.dart';
import 'package:document_app/core/design/motion/doxora_ambient.dart';
import 'package:document_app/core/design/motion/doxora_appear.dart';
import 'package:document_app/core/design/motion/doxora_arrival.dart';
import 'package:document_app/core/design/motion/doxora_reveal.dart';
import 'package:document_app/features/documents/presentation/document_thumbnail_view.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'components/harness.dart';

Widget _reveal(String? text) =>
    DoxoraReveal(child: text == null ? null : Text(text));

void main() {
  group('DoxoraReveal', () {
    testWidgets(
      'opens to its height while it fades in, and closes the same way',
      (tester) async {
        await pumpThemed(tester, _reveal(null));
        expect(find.text('bar'), findsNothing);
        await tester.pumpWidget(themed(_reveal('bar')));
        await tester.pump(const Duration(milliseconds: 60));
        // On its way: there, but not yet at its full height.
        final partial = tester.getSize(find.byType(DoxoraReveal)).height;
        await tester.pump(const Duration(seconds: 1));
        final full = tester.getSize(find.byType(DoxoraReveal)).height;
        expect(partial, lessThan(full));
        expect(find.text('bar'), findsOneWidget);
        // Closing keeps the bar while it leaves, then removes it.
        await tester.pumpWidget(themed(_reveal(null)));
        await tester.pump(const Duration(milliseconds: 30));
        expect(find.text('bar'), findsOneWidget);
        await tester.pump(const Duration(seconds: 1));
        expect(find.text('bar'), findsNothing);
        expect(tester.getSize(find.byType(DoxoraReveal)).height, 0);
      },
    );

    testWidgets('with reduced motion it opens and closes at once', (
      tester,
    ) async {
      await pumpThemed(tester, _reveal(null), reduced: true);
      await tester.pumpWidget(themed(_reveal('bar')));
      await tester.pump();
      expect(find.text('bar'), findsOneWidget);
      await tester.pumpWidget(themed(_reveal(null)));
      await tester.pump();
      await tester.pump();
      expect(find.text('bar'), findsNothing);
    });

    testWidgets('a bar that is there from the start is shown whole', (
      tester,
    ) async {
      await pumpThemed(tester, _reveal('bar'));
      expect(find.text('bar'), findsOneWidget);
      expect(tester.hasRunningAnimations, isFalse);
    });
  });

  group('DoxoraTick', () {
    testWidgets('shows a tick when chosen, keeps its room when not', (
      tester,
    ) async {
      await pumpThemed(tester, const DoxoraTick(selected: false));
      final room = tester.getSize(find.byType(DoxoraTick));
      expect(find.byType(DoxoraIcon), findsNothing);
      await tester.pumpWidget(themed(const DoxoraTick(selected: true)));
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(DoxoraIcon), findsOneWidget);
      expect(tester.getSize(find.byType(DoxoraTick)), room);
      await tester.pumpWidget(themed(const DoxoraTick(selected: false)));
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(DoxoraIcon), findsNothing);
    });
  });

  group('DoxoraSpinner', () {
    testWidgets(
      'is still where endless motion is off, and says nothing unless asked',
      (tester) async {
        await pumpThemed(tester, const DoxoraSpinner());
        expect(tester.hasRunningAnimations, isFalse);
        expect(
          find.byType(Semantics).evaluate().where((e) {
            return (e.widget as Semantics).properties.label != null;
          }),
          isEmpty,
        );
      },
    );

    testWidgets(
      'turns where it is allowed, and is read aloud when given a name',
      (tester) async {
        DoxoraAmbient.enabled = true;
        addTearDown(() => DoxoraAmbient.enabled = false);
        await pumpThemed(tester, const DoxoraSpinner(semanticLabel: 'Loading'));
        expect(tester.hasRunningAnimations, isTrue);
        expect(find.bySemanticsLabel('Loading'), findsOneWidget);
        await tester.pumpWidget(const SizedBox());
      },
    );

    testWidgets('stops with reduced motion', (tester) async {
      DoxoraAmbient.enabled = true;
      addTearDown(() => DoxoraAmbient.enabled = false);
      await pumpThemed(tester, const DoxoraSpinner(), reduced: true);
      expect(tester.hasRunningAnimations, isFalse);
    });
  });

  group('DoxoraProgress', () {
    testWidgets('a known share is spoken as a percentage', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpThemed(
        tester,
        const DoxoraProgress(value: 0.5, label: 'Page 2'),
      );
      await tester.pump(const Duration(seconds: 1));
      expect(tester.getSemantics(find.text('Page 2')).value, '50%');
      handle.dispose();
    });

    testWidgets(
      'an unknown share speaks no percentage and shows a running piece',
      (tester) async {
        final handle = tester.ensureSemantics();
        await pumpThemed(
          tester,
          const DoxoraProgress(label: 'Putting together'),
        );
        final semantics = tester.getSemantics(find.text('Putting together'));
        expect(semantics.label, 'Putting together');
        expect(semantics.value, isEmpty);
        // Still where endless motion is off: the piece stands at the start.
        expect(tester.hasRunningAnimations, isFalse);
        handle.dispose();
      },
    );

    testWidgets(
      'the running piece and the shine move only where motion is allowed',
      (tester) async {
        DoxoraAmbient.enabled = true;
        addTearDown(() => DoxoraAmbient.enabled = false);
        await pumpThemed(tester, const DoxoraProgress(label: 'Waiting'));
        expect(tester.hasRunningAnimations, isTrue);
        await tester.pumpWidget(const SizedBox());
        await pumpThemed(
          tester,
          const DoxoraProgress(value: 0.4, label: 'Half'),
        );
        await tester.pump(const Duration(seconds: 1));
        expect(tester.hasRunningAnimations, isTrue, reason: 'the shine');
        await tester.pumpWidget(const SizedBox());
        await pumpThemed(
          tester,
          const DoxoraProgress(value: 0.4, label: 'Half'),
          reduced: true,
        );
        await tester.pump(const Duration(seconds: 1));
        expect(tester.hasRunningAnimations, isFalse);
      },
    );

    testWidgets('a finished bar does not shine', (tester) async {
      DoxoraAmbient.enabled = true;
      addTearDown(() => DoxoraAmbient.enabled = false);
      await pumpThemed(tester, const DoxoraProgress(value: 1, label: 'Done'));
      await tester.pump(const Duration(seconds: 1));
      expect(tester.hasRunningAnimations, isFalse);
    });
  });

  group('DoxoraArrival', () {
    testWidgets('pops in and ends at its size', (tester) async {
      await pumpThemed(
        tester,
        const DoxoraArrival(
          child: SizedBox(width: 40, height: 40, key: Key('t')),
        ),
      );
      await tester.pump(const Duration(milliseconds: 40));
      final early = tester.getSize(find.byKey(const Key('t')));
      expect(
        early.width,
        40,
        reason: 'the layout never changes, only the paint',
      );
      await tester.pump(const Duration(seconds: 1));
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('a failure shakes and ends still; a shorter one ends sooner', (
      tester,
    ) async {
      await pumpThemed(
        tester,
        const DoxoraArrival(
          shake: true,
          duration: Duration(milliseconds: 200),
          child: SizedBox(width: 40, height: 40, key: Key('t')),
        ),
      );
      await tester.pump(const Duration(milliseconds: 60));
      expect(tester.hasRunningAnimations, isTrue);
      final left = tester.getTopLeft(find.byKey(const Key('t'))).dx;
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.hasRunningAnimations, isFalse);
      expect(tester.getTopLeft(find.byKey(const Key('t'))).dx, isNot(left));
    });

    testWidgets('with reduced motion it is just there', (tester) async {
      await pumpThemed(
        tester,
        const DoxoraArrival(
          shake: true,
          child: SizedBox(width: 40, height: 40),
        ),
        reduced: true,
      );
      expect(tester.hasRunningAnimations, isFalse);
    });
  });

  group('the entrance ledger forgets what left the list', () {
    testWidgets('an item that was removed comes in again when it returns', (
      tester,
    ) async {
      await tester.pumpWidget(const SizedBox());
      final ledger = DoxoraEntranceLedger()..begin(present: ['a', 'b']);
      expect(ledger.claim('a'), 0);
      expect(ledger.claim('b'), 1);
      tester.binding.scheduleFrame();
      await tester.pump();
      // "b" is removed (a delete, a filter) ...
      ledger.begin(present: ['a']);
      expect(ledger.claim('a'), isNull);
      tester.binding.scheduleFrame();
      await tester.pump();
      // ... and returns (an undo): it enters again, "a" does not.
      ledger.begin(present: ['a', 'b']);
      expect(ledger.claim('a'), isNull);
      expect(ledger.claim('b'), 0);
    });
  });

  group('the badge of a selected document', () {
    testWidgets('pops in, and is at rest afterwards', (tester) async {
      await pumpThemed(tester, const SelectedBadge());
      await tester.pump(const Duration(milliseconds: 30));
      expect(tester.hasRunningAnimations, isTrue);
      await tester.pump(const Duration(seconds: 1));
      expect(tester.hasRunningAnimations, isFalse);
      expect(find.byType(DoxoraIcon), findsOneWidget);
    });

    testWidgets('with reduced motion it is just there', (tester) async {
      await pumpThemed(tester, const SelectedBadge(), reduced: true);
      expect(tester.hasRunningAnimations, isFalse);
    });
  });
}
