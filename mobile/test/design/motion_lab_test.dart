// The motion lab and the benchmark runner (tool/motion_lab.dart,
// tool/motion_bench.dart): the runner's bookkeeping (what is cold, what is warm,
// what is idle), every case of the benchmark run once on the real components of
// the lab, and the controls of the lab (light and dark, three languages,
// reduced motion, slow motion, press effect).
import 'dart:convert';

import 'package:document_app/core/design/components/doxora_banner.dart';
import 'package:document_app/core/design/components/doxora_bottom_sheet.dart';
import 'package:document_app/core/design/components/doxora_chip.dart';
import 'package:document_app/core/design/components/doxora_dialog.dart';
import 'package:document_app/core/design/components/doxora_switch.dart';
import 'package:flutter/scheduler.dart' show timeDilation;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../tool/frame_stats.dart';
import '../../tool/motion_bench.dart';
import '../../tool/motion_lab.dart';

/// Frames made up by a test.
class _FakeFrames implements FrameSource {
  final List<FrameSample> pending = [];
  @override
  int drawn = 0;

  @override
  int interruptions = 0;

  @override
  List<FrameSample> take() {
    final taken = [...pending];
    pending.clear();
    return taken;
  }
}

/// A stage that does nothing but keep a clock, for the bookkeeping of the
/// runner. [leak] frames are drawn during every quiet wait of [idleWait].
class _ClockStage implements BenchStage {
  _ClockStage(this.frames, {this.leak = 0, this.idleWait});

  final _FakeFrames frames;
  final int leak;
  final Duration? idleWait;
  Duration now = Duration.zero;
  final List<Duration> waits = [];
  int runs = 0;

  @override
  Future<void> wait(Duration duration) async {
    waits.add(duration);
    now += duration;
    if (leak > 0 && duration == idleWait) frames.drawn += leak;
  }

  /// One run of a case: the first one has slow frames, the others fast.
  Future<void> run() async {
    runs++;
    final slow = runs == 1;
    for (var i = 0; i < 5; i++) {
      frames.pending.add(
        FrameSample(buildMs: 1, rasterMs: 1, totalMs: slow ? 40 : 8),
      );
      frames.drawn++;
    }
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

Future<void> _phone(WidgetTester tester) async {
  tester.view
    ..physicalSize = const Size(1080, 2436)
    ..devicePixelRatio = 2.75;
  addTearDown(tester.view.reset);
}

Future<void> _lab(
  WidgetTester tester, {
  LabControls? controls,
  FrameSource? frames,
}) async {
  await _phone(tester);
  await tester.pumpWidget(
    MotionLabApp(
      controls: controls,
      frames: frames ?? _FakeFrames(),
      wait: (d) => tester.pump(d),
    ),
  );
}

BenchStage _stageOf(WidgetTester tester) => tester.state(
  find.byWidgetPredicate((w) => w.runtimeType.toString() == '_LabPage'),
) as BenchStage;

void main() {
  group('the runner', () {
    test('keeps the cold run apart from the warm ones', () async {
      final frames = _FakeFrames();
      final stage = _ClockStage(frames);
      final runner = BenchRunner(
        stage,
        source: frames,
        cases: [BenchCase('x', 4, (_) => stage.run())],
        log: (_) {},
      );
      final result = await runner.runCase(runner.cases.first);
      expect(stage.runs, 4);
      expect(result.runs, 4);
      expect(result.cold.frames, 5);
      expect(result.cold.total.max, 40);
      expect(result.warm.frames, 15);
      expect(result.warm.total.max, 8);
    });

    test(
      'counts the frames drawn while nothing animates, and 0 when none are',
      () async {
        for (final leak in [0, 7]) {
          final frames = _FakeFrames();
          final stage = _ClockStage(
            frames,
            leak: leak,
            idleWait: const Duration(seconds: 3),
          );
          final runner = BenchRunner(
            stage,
            source: frames,
            cases: [BenchCase('x', 2, (_) => stage.run())],
            log: (_) {},
          );
          final result = await runner.runCase(runner.cases.first);
          expect(result.idleFrames, leak);
        }
      },
    );

    test(
      'says a case is invalid when the app left the foreground during it',
      () async {
        final frames = _FakeFrames();
        final stage = _ClockStage(frames);
        final runner = BenchRunner(
          stage,
          source: frames,
          cases: [
            BenchCase('x', 3, (_) async {
              await stage.run();
              // The screen went off in the middle of the case.
              if (stage.runs == 2) frames.interruptions++;
            }),
            BenchCase('y', 2, (_) => stage.run()),
          ],
          log: (_) {},
        );
        final x = await runner.runCase(runner.cases[0]);
        expect(x.interrupted, 1);
        expect(x.valid, isFalse);
        // The next case starts from what is already counted: it is not blamed.
        final y = await runner.runCase(runner.cases[1]);
        expect(y.interrupted, 0);
        expect(y.valid, isTrue);
        expect(benchTable([x, y]), contains('x (INVALID)'));
        expect(jsonEncode(x.toJson()), contains('"valid":false'));
      },
    );

    test('says a case is invalid when it drew no frame at all', () async {
      final frames = _FakeFrames();
      final stage = _ClockStage(frames);
      final runner = BenchRunner(
        stage,
        source: frames,
        // Nothing is drawn: the screen is off, or the case did nothing.
        cases: [BenchCase('quiet', 2, (_) async {})],
        log: (_) {},
      );
      final result = await runner.runCase(runner.cases.first);
      expect(result.warm.frames, 0);
      expect(result.valid, isFalse);
    });

    test(
      'empties the frames before a case, so that none leaks into the next',
      () async {
        final frames = _FakeFrames()
          ..pending.add(
            const FrameSample(buildMs: 1, rasterMs: 1, totalMs: 99),
          );
        final stage = _ClockStage(frames);
        final runner = BenchRunner(
          stage,
          source: frames,
          cases: [BenchCase('x', 2, (_) => stage.run())],
          log: (_) {},
        );
        final result = await runner.runCase(runner.cases.first);
        expect(result.cold.total.max, 40);
        expect(result.warm.total.max, 8);
      },
    );

    test('reports each case as a line that begins DOXORA_BENCH, and says when it is done', () async {
      final frames = _FakeFrames();
      final stage = _ClockStage(frames);
      final lines = <String>[];
      final runner = BenchRunner(
        stage,
        source: frames,
        cases: [
          BenchCase('one', 2, (_) => stage.run()),
          BenchCase('two', 2, (_) => stage.run()),
        ],
        log: lines.add,
      );
      final results = await runner.runAll();
      expect(results.map((r) => r.name), ['one', 'two']);
      expect(lines.where((l) => l.startsWith('DOXORA_BENCH {')), hasLength(2));
      expect(lines.first, startsWith('DOXORA_BENCH_INFO'));
      expect(lines.last, 'DOXORA_BENCH_DONE 2');
      // A test build is not a profile build, and the report says so.
      expect(lines.any((l) => l.startsWith('DOXORA_BENCH_WARNING')), isTrue);
    });
  });

  group('the cases', () {
    test(
      'have unique names, at least one run, the three press effects first',
      () {
        final cases = benchCases();
        expect(cases.map((c) => c.name).toSet(), hasLength(cases.length));
        expect(cases.every((c) => c.runs >= 1), isTrue);
        expect(cases.take(3).map((c) => c.name), [
          'press-sparkle',
          'press-ripple',
          'press-state-layer',
        ]);
      },
    );

    test('run short animations more, so that their frames add up', () {
      final runs = {for (final c in benchCases()) c.name: c.runs};
      // 12 frames a run at 60 Hz: 30 runs make 360, enough for a 99th percentile.
      expect(runs['chip-toggle'], greaterThanOrEqualTo(30));
      expect(runs['skeleton-run'], lessThan(runs['chip-toggle']!));
    });

    testWidgets(
      'every one runs once on the real components, and leaves the lab as it was',
      (tester) async {
        final controls = LabControls();
        await _lab(tester, controls: controls);
        final stage = _stageOf(tester);
        final runner = BenchRunner(
          stage,
          source: _FakeFrames(),
          cases: [for (final c in benchCases()) BenchCase(c.name, 1, c.run)],
          flush: const Duration(milliseconds: 50),
          idle: const Duration(milliseconds: 100),
          between: const Duration(milliseconds: 10),
          log: (_) {},
        );
        final names = <String>[];
        for (final c in runner.cases) {
          await runner.runCase(c);
          names.add(c.name);
          expect(tester.takeException(), isNull, reason: c.name);
        }
        expect(names, hasLength(benchCases().length));
        // What each case left behind: nothing open, the lab in its first look.
        expect(find.byType(DoxoraDialog), findsNothing);
        expect(find.byType(DoxoraBottomSheet), findsNothing);
        expect(find.byType(SnackBar), findsNothing);
        expect(find.byType(DoxoraBanner), findsNothing);
        expect(controls.dark, isFalse);
        expect(controls.pressEffect, PressEffect.stateLayer);
        // The touch targets are at the top of the lab; the cases scrolled it.
        await tester.drag(find.byType(Scrollable).first, const Offset(0, 3000));
        await tester.pump();
        expect(find.byType(DoxoraChip), findsOneWidget);
        expect(
          tester.widget<DoxoraChip>(find.byType(DoxoraChip)).selected,
          isTrue,
        );
        expect(
          tester.widget<DoxoraSwitch>(find.byType(DoxoraSwitch).last).value,
          isFalse,
        );
      },
    );
  });

  group('the lab', () {
    for (final dark in [false, true]) {
      for (final language in ['en', 'tr', 'ar']) {
        testWidgets('opens in ${dark ? 'dark' : 'light'}, $language', (
          tester,
        ) async {
          final controls = LabControls(dark: dark)..language = language;
          await _lab(tester, controls: controls);
          expect(tester.takeException(), isNull);
          expect(
            Directionality.of(tester.element(find.byType(Scaffold))),
            language == 'ar' ? TextDirection.rtl : TextDirection.ltr,
          );
          expect(
            Theme.of(tester.element(find.byType(Scaffold))).brightness,
            dark ? Brightness.dark : Brightness.light,
          );
        });
      }
    }

    testWidgets(
      'reduced motion is what Android\'s "Remove animations" gives the app',
      (tester) async {
        final controls = LabControls();
        await _lab(tester, controls: controls);
        MediaQueryData media() =>
            MediaQuery.of(tester.element(find.byType(Scaffold)));
        expect(media().disableAnimations, isFalse);
        controls.reduced = true;
        await tester.pump();
        expect(media().disableAnimations, isTrue);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'slow motion slows the framework, and leaving the lab gives its speed back',
      (tester) async {
        final controls = LabControls();
        await _lab(tester, controls: controls);
        controls.slow = 4;
        expect(timeDilation, 4);
        controls.slow = 8;
        expect(timeDilation, 8);
        controls.slow = 1;
        expect(timeDilation, 1);
        controls.slow = 8;
        await tester.pumpWidget(const SizedBox());
        expect(timeDilation, 1);
      },
    );

    testWidgets('the press effect changes the ripple of the whole lab', (
      tester,
    ) async {
      final controls = LabControls();
      await _lab(tester, controls: controls);
      InteractiveInkFeatureFactory splash() =>
          Theme.of(tester.element(find.byType(Scaffold))).splashFactory;
      expect(splash(), InkSparkle.splashFactory);
      controls.pressEffect = PressEffect.ripple;
      // The theme of the lab changes over its own duration, like the app's.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(splash(), InkRipple.splashFactory);
      controls.pressEffect = PressEffect.stateLayer;
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(splash(), NoSplash.splashFactory);
    });

    testWidgets('does not run the benchmark by itself unless told to', (
      tester,
    ) async {
      final frames = _FakeFrames();
      await _lab(tester, frames: frames);
      await tester.pump(const Duration(seconds: 30));
      expect(frames.drawn, 0);
      expect(find.textContaining('Running'), findsNothing);
    });

    testWidgets(
      'a touch of the harness is a real one: it presses the button and toggles the chip',
      (tester) async {
        await _lab(tester);
        final stage = _stageOf(tester);
        await stage.press(BenchTarget.chip);
        await tester.pump(const Duration(milliseconds: 400));
        expect(
          tester.widget<DoxoraChip>(find.byType(DoxoraChip)).selected,
          isTrue,
        );
        await stage.press(BenchTarget.chip);
        await tester.pump(const Duration(milliseconds: 400));
        expect(
          tester.widget<DoxoraChip>(find.byType(DoxoraChip)).selected,
          isFalse,
        );
      },
    );

    testWidgets('every play button of the lab works', (tester) async {
      await _lab(tester);
      for (final (label, open) in [
        ('Dialog', find.byType(DoxoraDialog)),
        ('Bottom sheet', find.byType(DoxoraBottomSheet)),
        ('Snackbar', find.byType(SnackBar)),
      ]) {
        await tester.tap(find.text(label));
        await tester.pump(const Duration(milliseconds: 500));
        expect(open, findsOneWidget, reason: label);
        await tester.binding.handlePopRoute();
        await tester.pump(const Duration(milliseconds: 500));
        if (label == 'Snackbar') {
          ScaffoldMessenger.of(tester.element(find.byType(Scaffold)))
              .clearSnackBars();
          await tester.pump(const Duration(milliseconds: 500));
        }
        expect(tester.takeException(), isNull, reason: label);
      }
      await tester.tap(find.text('Push a screen'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('The next screen'), findsWidgets);
      await tester.binding.handlePopRoute();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.scrollUntilVisible(find.text('Show the banner'), 300);
      await tester.tap(find.text('Show the banner'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(DoxoraBanner), findsOneWidget);
      await tester.pump(const Duration(seconds: 8));
    });
  });
}
