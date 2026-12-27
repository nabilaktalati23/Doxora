// The screen transition (P2-T6): a shared axis that follows the reading
// direction, in both directions of writing, with the timeline of the token file,
// and nothing moving when the system asks for animations to be disabled.
import 'package:document_app/app/app.dart';
import 'package:document_app/core/design/components/doxora_icon_button.dart';
import 'package:document_app/core/design/motion/doxora_page_transitions.dart';
import 'package:document_app/core/design/theme.dart';
import 'package:document_app/core/design/tokens.g.dart';
import 'package:document_app/core/locale/locale_controller.dart';
import 'package:document_app/core/theme/theme_mode_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _en = Locale('en');
const _tr = Locale('tr');
const _ar = Locale('ar');

int _taps = 0;

/// A page with a marker at the start of the reading direction and a button.
Widget _page(String name) => Scaffold(
  body: Column(
    children: [
      Align(
        alignment: AlignmentDirectional.topStart,
        child: SizedBox(key: ValueKey('$name-marker'), width: 100, height: 100),
      ),
      ElevatedButton(
        key: ValueKey('$name-button'),
        onPressed: () => _taps++,
        child: Text(name),
      ),
    ],
  ),
);

Future<GlobalKey<NavigatorState>> _pumpApp(
  WidgetTester tester,
  Locale locale, {
  bool reduced = false,
}) async {
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      FakeAccessibilityFeatures(disableAnimations: reduced);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  final navigator = GlobalKey<NavigatorState>();
  await tester.pumpWidget(
    MaterialApp(
      navigatorKey: navigator,
      locale: locale,
      supportedLocales: const [_en, _tr, _ar],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: DoxoraTheme.light(locale),
      home: _page('A'),
    ),
  );
  return navigator;
}

/// Pushes page B and goes to the first frame in which it is on screen. Flutter
/// builds every new route hidden for its first frame; the clock does not move.
Future<void> _push(
  WidgetTester tester,
  GlobalKey<NavigatorState> navigator,
) async {
  navigator.currentState!.push(
    MaterialPageRoute<void>(builder: (_) => _page('B')),
  );
  await tester.pump();
  await tester.pump();
}

Finder _marker(String page) =>
    find.byKey(ValueKey('$page-marker'), skipOffstage: false);

double _x(WidgetTester tester, String page) =>
    tester.getTopLeft(_marker(page)).dx;

/// How opaque a page is: its own fades, one inside the other.
double _opacity(WidgetTester tester, String page) {
  final fades = tester.widgetList<FadeTransition>(
    find.ancestor(of: _marker(page), matching: find.byType(FadeTransition)),
  );
  return fades.fold(1.0, (product, fade) => product * fade.opacity.value);
}

/// Where each screen should be, from the token file, `elapsed` into the
/// transition (or, for a pop, `elapsed` into the way back, as a position on
/// the same timeline).
({double entering, double leaving}) _phases(double position) {
  final split =
      DoxoraDurations.fast.inMicroseconds /
      DoxoraDurations.moderate.inMicroseconds;
  return (
    entering: Interval(split, 1, curve: DoxoraEasing.enter).transform(position),
    leaving: Interval(0, split, curve: DoxoraEasing.exit).transform(position),
  );
}

double _position(int milliseconds) =>
    (milliseconds * 1000) / DoxoraDurations.moderate.inMicroseconds;

/// Moves the clock forward to [target] milliseconds into an animation, from
/// [now].
Future<int> _advance(WidgetTester tester, int now, int target) async {
  if (target > now) await tester.pump(Duration(milliseconds: target - now));
  return target;
}

void main() {
  setUp(() => _taps = 0);

  test(
    'the transition is registered for every platform, with the token time',
    () {
      final theme = DoxoraTheme.light(_en);
      for (final platform in TargetPlatform.values) {
        expect(
          theme.pageTransitionsTheme.builders[platform],
          isA<DoxoraPageTransitionsBuilder>(),
          reason: platform.name,
        );
      }
      const builder = DoxoraPageTransitionsBuilder();
      expect(builder.transitionDuration, DoxoraDurations.moderate);
      expect(builder.reverseTransitionDuration, DoxoraDurations.moderate);
      expect(builder.transitionDuration, const Duration(milliseconds: 280));
    },
  );

  test(
    'the old screen leaves during fast and the new one enters in the rest',
    () {
      // Derived from two tokens: 120 ms of 280 ms.
      expect(DoxoraPageTransitionsBuilder.outShare, closeTo(120 / 280, 1e-12));
    },
  );

  for (final entry in {'English': _en, 'Turkish': _tr, 'Arabic': _ar}.entries) {
    final locale = entry.value;
    final rtl = locale == _ar;
    final direction = rtl ? -1.0 : 1.0;

    group('${entry.key} (${rtl ? 'right to left' : 'left to right'})', () {
      testWidgets(
        'going deeper: the old screen leaves first, the new one enters from the end',
        (tester) async {
          final navigator = await _pumpApp(tester, locale);
          final restA = _x(tester, 'A');
          await _push(tester, navigator);
          var now = 0;

          for (final milliseconds in [0, 40, 120, 200, 280]) {
            now = await _advance(tester, now, milliseconds);
            final phases = _phases(_position(milliseconds));
            final reason = 't = $milliseconds ms';
            // The old screen: out by 12 dp toward the start, fading away.
            expect(
              _x(tester, 'A') - restA,
              closeTo(direction * -12 * phases.leaving, 0.05),
              reason: 'old, $reason',
            );
            expect(
              _opacity(tester, 'A'),
              closeTo(1 - phases.leaving, 0.01),
              reason: 'old, $reason',
            );
            // The new screen: in from 24 dp at the end, fading in.
            expect(
              _x(tester, 'B') - restA,
              closeTo(direction * 24 * (1 - phases.entering), 0.05),
              reason: 'new, $reason',
            );
            expect(
              _opacity(tester, 'B'),
              closeTo(phases.entering, 0.01),
              reason: 'new, $reason',
            );
          }

          // Typed by hand from the approved identity: 24 dp in, 12 dp out, from the end side.
          await tester.pumpAndSettle();
          expect(_x(tester, 'B') - restA, closeTo(0, 1e-9));
          expect(_opacity(tester, 'B'), 1);
        },
      );

      testWidgets('the starting positions, typed by hand', (tester) async {
        final navigator = await _pumpApp(tester, locale);
        final restA = _x(tester, 'A');
        await _push(tester, navigator);
        // At the first frame the new screen is 24 dp toward the end and invisible.
        expect(_x(tester, 'B') - restA, closeTo(direction * 24, 0.05));
        expect(_opacity(tester, 'B'), 0);
        expect(_opacity(tester, 'A'), 1);
        // When the old screen has left (120 ms) it is 12 dp toward the start and gone.
        await tester.pump(const Duration(milliseconds: 120));
        expect(_x(tester, 'A') - restA, closeTo(direction * -12, 0.05));
        expect(_opacity(tester, 'A'), closeTo(0, 0.01));
        await tester.pumpAndSettle();
      });

      testWidgets('going back plays it in reverse', (tester) async {
        final navigator = await _pumpApp(tester, locale);
        final restA = _x(tester, 'A');
        await _push(tester, navigator);
        await tester.pumpAndSettle();

        navigator.currentState!.pop();
        await tester.pump();
        var now = 0;
        for (final milliseconds in [0, 80, 160, 240, 280]) {
          now = await _advance(tester, now, milliseconds);
          // The way back runs the same timeline from its end.
          final phases = _phases(1 - _position(milliseconds));
          final reason = 'back, t = $milliseconds ms';
          expect(
            _x(tester, 'B') - restA,
            closeTo(direction * 24 * (1 - phases.entering), 0.05),
            reason: 'leaving, $reason',
          );
          expect(
            _opacity(tester, 'B'),
            closeTo(phases.entering, 0.01),
            reason: 'leaving, $reason',
          );
          expect(
            _x(tester, 'A') - restA,
            closeTo(direction * -12 * phases.leaving, 0.05),
            reason: 'returning, $reason',
          );
          expect(
            _opacity(tester, 'A'),
            closeTo(1 - phases.leaving, 0.01),
            reason: 'returning, $reason',
          );
        }
        await tester.pumpAndSettle();
        expect(_x(tester, 'A') - restA, closeTo(0, 1e-9));
        expect(_opacity(tester, 'A'), 1);
      });

      testWidgets(
        'the screen under the leaving one keeps the canvas behind it',
        (tester) async {
          final navigator = await _pumpApp(tester, locale);
          final canvas = DoxoraTheme.light(locale).scaffoldBackgroundColor;
          await _push(tester, navigator);
          await tester.pump(
            const Duration(milliseconds: 120),
          ); // old gone, new not yet there
          final behindOld = tester
              .widgetList<ColoredBox>(
                find.ancestor(
                  of: _marker('A'),
                  matching: find.byType(ColoredBox),
                ),
              )
              .where((box) => box.color == canvas);
          expect(
            behindOld,
            isNotEmpty,
            reason: 'the window would show through',
          );
          // Nothing hides what is under the new screen while it is still invisible.
          final behindNew = tester
              .widgetList<ColoredBox>(
                find.ancestor(
                  of: _marker('B'),
                  matching: find.byType(ColoredBox),
                ),
              )
              .where((box) => box.color.a == 0);
          expect(behindNew, isNotEmpty);
          await tester.pumpAndSettle();
        },
      );
    });
  }

  group('timing', () {
    testWidgets('the transition takes the token time, both ways', (
      tester,
    ) async {
      final navigator = await _pumpApp(tester, _en);
      await _push(tester, navigator);
      final route = ModalRoute.of(tester.element(_marker('B')))!;
      await tester.pump(const Duration(milliseconds: 270));
      expect(route.animation!.status, AnimationStatus.forward);
      await tester.pump(const Duration(milliseconds: 15));
      expect(route.animation!.status, AnimationStatus.completed);

      navigator.currentState!.pop();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 270));
      expect(route.animation!.status, AnimationStatus.reverse);
      await tester.pump(const Duration(milliseconds: 15));
      expect(route.animation!.status, AnimationStatus.dismissed);
    });

    testWidgets('the first screen does not animate in', (tester) async {
      await _pumpApp(tester, _en);
      expect(_opacity(tester, 'A'), 1);
      expect(_x(tester, 'A'), 0);
    });
  });

  group('reduced motion', () {
    for (final locale in [_en, _ar]) {
      testWidgets(
        '${locale.languageCode}: nothing slides or fades, at any moment',
        (tester) async {
          final navigator = await _pumpApp(tester, locale, reduced: true);
          final restA = _x(tester, 'A');
          await _push(tester, navigator);
          for (var milliseconds = 0; milliseconds <= 40; milliseconds += 5) {
            expect(
              _x(tester, 'B') - restA,
              closeTo(0, 1e-9),
              reason: 'new, $milliseconds ms',
            );
            expect(_opacity(tester, 'B'), 1, reason: 'new, $milliseconds ms');
            await tester.pump(const Duration(milliseconds: 5));
          }
          await tester.pumpAndSettle();

          navigator.currentState!.pop();
          await tester.pump();
          for (var milliseconds = 0; milliseconds <= 40; milliseconds += 5) {
            expect(
              _x(tester, 'A') - restA,
              closeTo(0, 1e-9),
              reason: 'back, $milliseconds ms',
            );
            expect(_opacity(tester, 'A'), 1, reason: 'back, $milliseconds ms');
            await tester.pump(const Duration(milliseconds: 5));
          }
          await tester.pumpAndSettle();
        },
      );
    }

    testWidgets(
      'the route itself finishes at once (Flutter shortens its animations)',
      (tester) async {
        final navigator = await _pumpApp(tester, _en, reduced: true);
        await _push(tester, navigator);
        final route = ModalRoute.of(tester.element(_marker('B')))!;
        await tester.pump(const Duration(milliseconds: 30));
        expect(route.animation!.status, AnimationStatus.completed);
      },
    );

    testWidgets('the setting is followed when it changes', (tester) async {
      final navigator = await _pumpApp(tester, _en);
      final restA = _x(tester, 'A');
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      await tester.pump();
      await _push(tester, navigator);
      expect(_x(tester, 'B') - restA, closeTo(0, 1e-9));
      expect(_opacity(tester, 'B'), 1);
      await tester.pumpAndSettle();
    });
  });

  group('the screen stays usable', () {
    testWidgets(
      'a button works on the new screen, and again on the old one after going back',
      (tester) async {
        final navigator = await _pumpApp(tester, _en);
        await _push(tester, navigator);
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('B-button')));
        expect(_taps, 1);
        navigator.currentState!.pop();
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('A-button')));
        expect(_taps, 2);
      },
    );
  });

  group('in the real app', () {
    for (final entry in {'English': 'en', 'Arabic': 'ar'}.entries) {
      testWidgets(
        '${entry.key}: Home to Settings slides from the end of the reading direction',
        (tester) async {
          SharedPreferences.setMockInitialValues({
            LocaleController.storageKey: entry.value,
          });
          final preferences = await SharedPreferences.getInstance();
          await tester.pumpWidget(
            DoxoraApp(
              localeController: await LocaleController.load(preferences, const [
                _en,
              ]),
              themeModeController: await ThemeModeController.load(preferences),
            ),
          );
          await tester.pumpAndSettle();
          final direction = entry.value == 'ar' ? -1.0 : 1.0;

          await tester.tap(find.byType(DoxoraIconButton));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 120));
          final screens = find.byType(Scaffold, skipOffstage: false);
          expect(screens, findsNWidgets(2));
          // Home (below) has left by 12 dp; Settings (above) waits 24 dp toward the end.
          expect(
            tester.getTopLeft(screens.first).dx,
            closeTo(direction * -12, 0.05),
          );
          expect(
            tester.getTopLeft(screens.last).dx,
            closeTo(direction * 24, 0.05),
          );
          await tester.pumpAndSettle();
          expect(tester.getTopLeft(find.byType(Scaffold).last).dx, 0);
        },
      );
    }
  });
}
