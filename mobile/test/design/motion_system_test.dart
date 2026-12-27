// The central motion system: the entrance of things (and its stagger), the
// ledger that makes a long list play it once, endless motion and its off switch,
// the change between states, the success mark, and the routes that come up.
import 'package:document_app/core/design/components/doxora_empty_state.dart';
import 'package:document_app/core/design/components/doxora_success_mark.dart';
import 'package:document_app/core/design/icons/icons.g.dart';
import 'package:document_app/core/design/motion/doxora_ambient.dart';
import 'package:document_app/core/design/motion/doxora_appear.dart';
import 'package:document_app/core/design/motion/doxora_routes.dart';
import 'package:document_app/core/design/motion/doxora_state_switcher.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'components/harness.dart';

double _opacityOf(WidgetTester tester, String text) {
  final fade = tester.widget<FadeTransition>(
    find
        .ancestor(of: find.text(text), matching: find.byType(FadeTransition))
        .first,
  );
  return fade.opacity.value;
}

void main() {
  group('DoxoraAppear', () {
    testWidgets('starts hidden and ends whole', (tester) async {
      await pumpThemed(tester, const DoxoraAppear(child: Text('hello')));
      expect(_opacityOf(tester, 'hello'), lessThan(0.2));
      await tester.pump(const Duration(seconds: 1));
      expect(_opacityOf(tester, 'hello'), 1);
      expect(find.text('hello'), findsOneWidget);
    });

    testWidgets('a row comes in one after the other, 30 ms apart', (
      tester,
    ) async {
      await pumpThemed(
        tester,
        const Column(
          children: [
            DoxoraAppear(index: 0, child: Text('zero')),
            DoxoraAppear(index: 3, child: Text('three')),
          ],
        ),
      );
      // 60 ms in: the first has moved, the fourth (90 ms of waiting) has not.
      await tester.pump(const Duration(milliseconds: 60));
      expect(_opacityOf(tester, 'zero'), greaterThan(0));
      expect(_opacityOf(tester, 'three'), 0);
      await tester.pump(const Duration(seconds: 1));
      expect(_opacityOf(tester, 'three'), 1);
    });

    testWidgets('past the fourth place they all wait the same', (tester) async {
      await pumpThemed(
        tester,
        const Column(
          children: [
            DoxoraAppear(index: 4, child: Text('four')),
            DoxoraAppear(index: 40, child: Text('forty')),
          ],
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));
      expect(_opacityOf(tester, 'four'), _opacityOf(tester, 'forty'));
      await tester.pump(const Duration(seconds: 1));
    });

    testWidgets('with reduced motion it is there at once', (tester) async {
      await pumpThemed(
        tester,
        const DoxoraAppear(index: 3, child: Text('hello')),
        reduced: true,
      );
      expect(_opacityOf(tester, 'hello'), 1);
    });

    testWidgets('a child that must not play is there at once', (tester) async {
      await pumpThemed(
        tester,
        const DoxoraAppear(animate: false, child: Text('hello')),
      );
      expect(_opacityOf(tester, 'hello'), 1);
    });

    testWidgets('a change of "animate" does not stop it half way', (
      tester,
    ) async {
      Widget build(bool animate) =>
          DoxoraAppear(animate: animate, child: const Text('hello'));
      await pumpThemed(tester, build(true));
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pumpWidget(
        // The same place in the tree, the same kind of widget.
        themed(build(false)),
      );
      expect(tester.takeException(), isNull);
      await tester.pump(const Duration(seconds: 1));
    });

    testWidgets('it leaves nothing running when it is done', (tester) async {
      await pumpThemed(tester, const DoxoraAppear(child: Text('hello')));
      await tester.pump(const Duration(seconds: 1));
      expect(tester.hasRunningAnimations, isFalse);
    });
  });

  group('DoxoraEntranceLedger', () {
    testWidgets('the unseen items of one frame enter in turn, once', (
      tester,
    ) async {
      await tester.pumpWidget(const SizedBox());
      final ledger = DoxoraEntranceLedger()..begin();
      expect(ledger.claim('a'), 0);
      expect(ledger.claim('b'), 1);
      expect(ledger.claim('a'), isNull);
      expect(ledger.claim('c'), 2);
    });

    testWidgets(
      'an item built after the frame (scrolled in) is just there, and marked',
      (tester) async {
        await tester.pumpWidget(const SizedBox());
        final ledger = DoxoraEntranceLedger()..begin();
        expect(ledger.claim('a'), 0);
        // The frame that follows closes the wave (in the app a list is built
        // inside a frame, so it closes at the end of that frame).
        tester.binding.scheduleFrame();
        await tester.pump();
        expect(ledger.claim('late'), isNull);
        // A new wave: a new item enters, the late one does not come back.
        ledger.begin();
        expect(ledger.claim('late'), isNull);
        expect(ledger.claim('new'), 0);
      },
    );

    testWidgets('reset plays everything again (another layout)', (
      tester,
    ) async {
      await tester.pumpWidget(const SizedBox());
      final ledger = DoxoraEntranceLedger()..begin();
      expect(ledger.claim('a'), 0);
      tester.binding.scheduleFrame();
      await tester.pump();
      ledger
        ..reset()
        ..begin();
      expect(ledger.claim('a'), 0);
    });
  });

  group('DoxoraLoop', () {
    Widget loop() => DoxoraLoop(
      period: const Duration(seconds: 1),
      rest: 0.25,
      builder: (context, t, _) => Text('t=${t.toStringAsFixed(2)}'),
    );

    testWidgets('rests at its pose when endless motion is off', (tester) async {
      await pumpThemed(tester, loop());
      expect(find.text('t=0.25'), findsOneWidget);
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('runs when it is on, and the phone setting stops it again', (
      tester,
    ) async {
      DoxoraAmbient.enabled = true;
      addTearDown(() => DoxoraAmbient.enabled = false);
      await pumpThemed(tester, loop());
      expect(tester.hasRunningAnimations, isTrue);
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('t=0.50'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      await pumpThemed(tester, loop(), reduced: true);
      expect(tester.hasRunningAnimations, isFalse);
      expect(find.text('t=0.25'), findsOneWidget);
    });

    testWidgets('stops while its screen is covered (a muted ticker)', (
      tester,
    ) async {
      DoxoraAmbient.enabled = true;
      addTearDown(() => DoxoraAmbient.enabled = false);
      await tester.pumpWidget(
        MaterialApp(home: TickerMode(enabled: false, child: loop())),
      );
      await tester.pump(const Duration(milliseconds: 500));
      // Time passed, the picture did not move.
      expect(find.text('t=0.00'), findsOneWidget);
    });
  });

  group('DoxoraStateSwitcher', () {
    Widget at(String state) => DoxoraStateSwitcher(
      child: KeyedSubtree(key: ValueKey(state), child: Text(state)),
    );

    testWidgets('the old state leaves while the new one arrives', (
      tester,
    ) async {
      await pumpThemed(tester, at('loading'));
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpWidget(themed(at('content')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      // Not a cut: both are on screen for a moment.
      expect(find.text('content'), findsOneWidget);
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('loading'), findsNothing);
      expect(find.text('content'), findsOneWidget);
    });

    testWidgets('with reduced motion the change is immediate', (tester) async {
      await pumpThemed(tester, at('loading'), reduced: true);
      await tester.pumpWidget(themed(at('content')));
      await tester.pump();
      expect(find.text('loading'), findsNothing);
    });
  });

  group('the states of a place', () {
    testWidgets('an empty state fades up and its icon tile ends at rest', (
      tester,
    ) async {
      await pumpThemed(
        tester,
        DoxoraEmptyState(icon: DoxoraIcons.folder, title: 'Nothing here'),
      );
      expect(_opacityOf(tester, 'Nothing here'), lessThan(0.5));
      await tester.pump(const Duration(seconds: 1));
      expect(_opacityOf(tester, 'Nothing here'), 1);
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('a failure shakes once and ends still', (tester) async {
      await pumpThemed(tester, const DoxoraErrorState(title: 'It failed'));
      await tester.pump(const Duration(milliseconds: 120));
      expect(tester.hasRunningAnimations, isTrue);
      await tester.pump(const Duration(seconds: 1));
      expect(tester.hasRunningAnimations, isFalse);
      expect(find.text('It failed'), findsOneWidget);
    });
  });

  group('DoxoraSuccessMark', () {
    testWidgets('pops in and settles, once', (tester) async {
      await pumpThemed(tester, const DoxoraSuccessMark(size: 40));
      expect(tester.hasRunningAnimations, isTrue);
      await tester.pump(const Duration(seconds: 1));
      expect(tester.hasRunningAnimations, isFalse);
      expect(
        tester.getSize(find.byType(DoxoraSuccessMark)),
        const Size(60, 60),
      );
    });

    testWidgets('with reduced motion it is whole at once', (tester) async {
      await pumpThemed(tester, const DoxoraSuccessMark(), reduced: true);
      expect(tester.hasRunningAnimations, isFalse);
    });
  });

  group('DoxoraRoutes.rise', () {
    Future<void> open(WidgetTester tester, {bool reduced = false}) async {
      await pumpThemed(
        tester,
        Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.of(context).push<void>(
              DoxoraRoutes.rise<void>((_) => const Scaffold(body: Text('up'))),
            ),
            child: const Text('go'),
          ),
        ),
        reduced: reduced,
      );
      await tester.tap(find.text('go'));
      await tester.pump();
    }

    testWidgets('comes up with a fade and ends whole; back goes down', (
      tester,
    ) async {
      await open(tester);
      await tester.pump(const Duration(milliseconds: 80));
      final fade = tester.widget<FadeTransition>(
        find
            .ancestor(
              of: find.text('up'),
              matching: find.byType(FadeTransition),
            )
            .first,
      );
      expect(fade.opacity.value, inInclusiveRange(0.01, 0.99));
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('up'), findsOneWidget);
      Navigator.of(tester.element(find.text('up'))).pop();
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('up'), findsNothing);
    });

    testWidgets('with reduced motion the screen is simply there', (
      tester,
    ) async {
      await open(tester, reduced: true);
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('up'), findsOneWidget);
    });
  });
}
