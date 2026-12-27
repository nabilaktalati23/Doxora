// The motion benchmark: runs each animation of the app again and again, by
// itself (no finger, no adb input), and measures every frame it draws.
//
// A developer tool, not part of the app. It runs inside tool/motion_lab.dart
// and must be run from a **profile** build on the phone: a debug build is
// slower than the app will ever be, so its numbers mean nothing.
//
//   flutter build apk --profile -t tool/motion_lab.dart --dart-define=DOXORA_BENCH=auto
//
// For each case it reports the frame times (build, raster, and the whole frame)
// at the 50th, 90th, 95th and 99th percentile and the maximum, how many frames
// missed their time, the cold run apart from the warm ones, and how many frames
// were drawn while nothing was animating (which must be 0). Each result is one
// line in the log, beginning `DOXORA_BENCH`, with JSON after it.
//
// The numbers are for judging the motion of Doxora against the proposed budget
// (frame_stats.dart); they are not a promise. The percentiles are only as good
// as the number of frames behind them, and the report says when there are too
// few.
import 'dart:async';
import 'dart:convert';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import 'frame_stats.dart';

/// What a case touches.
enum BenchTarget { button, chip, toggle, segmented }

/// How a press is shown on the screen.
enum PressEffect {
  /// Material's own: the ripple drawn with a small shader (the default on
  /// Android).
  sparkle,

  /// The classic ripple, drawn without a shader.
  ripple,

  /// No ripple; only the state layer and the press scale of Doxora.
  stateLayer,
}

/// The screen the benchmark runs on. The lab implements it with the real
/// components of the app, and a test with a stand-in.
abstract class BenchStage {
  /// Waits [duration]: real time in the lab, pumped time in a test.
  Future<void> wait(Duration duration);

  /// A touch on [target], held for [hold], at [where] inside it. It is a
  /// pointer event given to the framework, so the real press feedback and the
  /// real ink run.
  Future<void> press(
    BenchTarget target, {
    Duration hold = const Duration(milliseconds: 120),
    Alignment where = Alignment.center,
  });

  void setPressEffect(PressEffect effect);
  Future<void> setDark(bool dark);
  Future<void> pushPage();
  Future<void> popPage();
  Future<void> openDialog();
  Future<void> closeDialog();
  Future<void> openSheet();
  Future<void> closeSheet();
  Future<void> showSnack();
  Future<void> hideSnack();
  Future<void> setBanner(bool shown);
  Future<void> setProgress(double value);
  Future<void> reloadSkeleton();
}

/// Where the frames come from: the engine on the phone, a list in a test.
abstract class FrameSource {
  /// Frames drawn so far, whatever the case (to see that none is drawn when
  /// nothing animates).
  int get drawn;

  /// How many times the app has left the foreground so far.
  int get interruptions;

  /// The timings reported since the last call, and forgets them.
  List<FrameSample> take();
}

/// The frames of the real engine: the timing of each (build, raster, total) and
/// a count of every frame drawn.
class EngineFrameSource with WidgetsBindingObserver implements FrameSource {
  EngineFrameSource() {
    WidgetsBinding.instance.addObserver(this);
    SchedulerBinding.instance.addTimingsCallback(_report);
    SchedulerBinding.instance.addPersistentFrameCallback((_) => _drawn++);
  }

  final List<FrameSample> _samples = [];
  int _drawn = 0;
  int _interruptions = 0;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) _interruptions++;
  }

  void _report(List<FrameTiming> timings) {
    for (final t in timings) {
      _samples.add(
        FrameSample(
          buildMs: t.buildDuration.inMicroseconds / 1000,
          rasterMs: t.rasterDuration.inMicroseconds / 1000,
          totalMs: t.totalSpan.inMicroseconds / 1000,
        ),
      );
    }
  }

  @override
  int get drawn => _drawn;

  @override
  int get interruptions => _interruptions;

  @override
  List<FrameSample> take() {
    final taken = [..._samples];
    _samples.clear();
    return taken;
  }
}

/// One animation to measure: [run] does it once and returns when it is over.
class BenchCase {
  const BenchCase(this.name, this.runs, this.run);

  final String name;

  /// How many times it is run: the first is the cold one. Short animations are
  /// run more, so that the frames add up to enough for a 99th percentile.
  final int runs;
  final Future<void> Function(BenchStage stage) run;
}

/// The cases, in the order they are run. The three ways of showing a press come
/// first, one after the other, so that the first press of each is really the
/// first of its kind in the life of the app.
List<BenchCase> benchCases() => [
  BenchCase('press-sparkle', 30, (s) async {
    s.setPressEffect(PressEffect.sparkle);
    await s.press(BenchTarget.button);
    await s.wait(const Duration(milliseconds: 450));
  }),
  BenchCase('press-ripple', 30, (s) async {
    s.setPressEffect(PressEffect.ripple);
    await s.press(BenchTarget.button);
    await s.wait(const Duration(milliseconds: 450));
  }),
  BenchCase('press-state-layer', 30, (s) async {
    s.setPressEffect(PressEffect.stateLayer);
    await s.press(BenchTarget.button);
    await s.wait(const Duration(milliseconds: 450));
  }),
  BenchCase('chip-toggle', 30, (s) async {
    await s.press(BenchTarget.chip);
    await s.wait(const Duration(milliseconds: 350));
  }),
  BenchCase('switch-toggle', 30, (s) async {
    await s.press(BenchTarget.toggle);
    await s.wait(const Duration(milliseconds: 350));
  }),
  BenchCase('segmented-change', 30, (s) async {
    await s.press(BenchTarget.segmented, where: const Alignment(0.8, 0));
    await s.wait(const Duration(milliseconds: 350));
    await s.press(BenchTarget.segmented, where: const Alignment(-0.8, 0));
    await s.wait(const Duration(milliseconds: 350));
  }),
  BenchCase('page-push-pop', 20, (s) async {
    await s.pushPage();
    await s.wait(const Duration(milliseconds: 450));
    await s.popPage();
    await s.wait(const Duration(milliseconds: 450));
  }),
  BenchCase('dialog-open-close', 20, (s) async {
    await s.openDialog();
    await s.wait(const Duration(milliseconds: 450));
    await s.closeDialog();
    await s.wait(const Duration(milliseconds: 450));
  }),
  BenchCase('sheet-open-close', 20, (s) async {
    await s.openSheet();
    await s.wait(const Duration(milliseconds: 450));
    await s.closeSheet();
    await s.wait(const Duration(milliseconds: 450));
  }),
  BenchCase('snackbar-show-hide', 20, (s) async {
    await s.showSnack();
    await s.wait(const Duration(milliseconds: 450));
    await s.hideSnack();
    await s.wait(const Duration(milliseconds: 450));
  }),
  BenchCase('banner-appear', 30, (s) async {
    await s.setBanner(true);
    await s.wait(const Duration(milliseconds: 400));
    await s.setBanner(false);
    await s.wait(const Duration(milliseconds: 100));
  }),
  BenchCase('progress-steps', 10, (s) async {
    for (final v in [0.0, 0.2, 0.4, 0.6, 0.8, 1.0]) {
      await s.setProgress(v);
      await s.wait(const Duration(milliseconds: 400));
    }
  }),
  BenchCase('theme-switch', 20, (s) async {
    await s.setDark(true);
    await s.wait(const Duration(milliseconds: 550));
    await s.setDark(false);
    await s.wait(const Duration(milliseconds: 550));
  }),
  // The skeleton's own run is six seconds, so three runs are enough frames.
  BenchCase('skeleton-run', 3, (s) async {
    await s.reloadSkeleton();
    await s.wait(const Duration(milliseconds: 6300));
  }),
];

/// Runs the cases and reports.
class BenchRunner {
  BenchRunner(
    this.stage, {
    required this.source,
    List<BenchCase>? cases,
    this.flush = const Duration(milliseconds: 1500),
    this.idle = const Duration(seconds: 3),
    this.between = const Duration(milliseconds: 150),
    void Function(String line)? log,
  }) : cases = cases ?? benchCases(),
       log = log ?? debugPrint;

  final BenchStage stage;
  final FrameSource source;
  final List<BenchCase> cases;

  /// How long to wait for the engine to hand over the timings of the frames it
  /// has drawn (it reports them in batches).
  final Duration flush;

  /// How long nothing should be drawn after a case.
  final Duration idle;

  /// The pause between two runs of a case.
  final Duration between;
  final void Function(String line) log;

  /// Runs every case once in order and returns their results.
  Future<List<CaseResult>> runAll() async {
    final info = {
      'mode': kReleaseMode ? 'release' : (kProfileMode ? 'profile' : 'debug'),
      'refreshRate': PlatformDispatcher.instance.views.isEmpty
          ? 0
          : PlatformDispatcher.instance.views.first.display.refreshRate,
      'cases': cases.length,
    };
    log('DOXORA_BENCH_INFO ${jsonEncode(info)}');
    if (!kProfileMode) {
      log('DOXORA_BENCH_WARNING not a profile build: these times mean nothing');
    }
    final results = <CaseResult>[];
    for (final c in cases) {
      final result = await runCase(c);
      results.add(result);
      log('DOXORA_BENCH ${jsonEncode(result.toJson())}');
    }
    log('DOXORA_BENCH_DONE ${results.length}');
    return results;
  }

  /// Runs one case: the cold run, the warm ones, and a quiet time after them.
  Future<CaseResult> runCase(BenchCase c) async {
    await stage.wait(flush);
    source.take();
    final interruptedBefore = source.interruptions;

    await c.run(stage);
    await stage.wait(flush);
    final cold = FrameStats(source.take());

    for (var i = 1; i < c.runs; i++) {
      await stage.wait(between);
      await c.run(stage);
    }
    // The tail of the last run, then the quiet time: any frame drawn in it is a
    // frame that nothing asked for.
    await stage.wait(const Duration(milliseconds: 500));
    final before = source.drawn;
    await stage.wait(idle);
    final idleFrames = source.drawn - before;
    await stage.wait(flush);
    final warm = FrameStats(source.take());

    return CaseResult(
      name: c.name,
      cold: cold,
      warm: warm,
      runs: c.runs,
      idleFrames: idleFrames,
      interrupted: source.interruptions - interruptedBefore,
    );
  }
}

/// The results as a table of lines for a person: one row per case.
String benchTable(List<CaseResult> results) {
  String ms(double v) => v.toStringAsFixed(1).padLeft(5);
  final out = StringBuffer(
    'case                 frames  build p95  raster p95  total p50  p90  p95  p99  max  late  >33  idle  cold(max)\n',
  );
  for (final r in results) {
    final w = r.warm;
    out.writeln(
      '${(r.valid ? r.name : '${r.name} (INVALID)').padRight(20)} ${'${w.frames}'.padLeft(6)}  '
      '${ms(w.build.p95)}      ${ms(w.raster.p95)}       '
      '${ms(w.total.p50)} ${ms(w.total.p90)} ${ms(w.total.p95)} '
      '${w.enoughForP99 ? ms(w.total.p99) : '  n/a'} ${ms(w.total.max)}  '
      '${'${w.late}'.padLeft(4)} ${'${w.veryLate}'.padLeft(4)}  '
      '${'${r.idleFrames}'.padLeft(4)}  ${ms(r.cold.total.max)}',
    );
  }
  return out.toString();
}
