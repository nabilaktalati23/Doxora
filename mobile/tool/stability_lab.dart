// Replays a recording of the live scanner through the old frame logic and the
// page tracker and prints how steady each frame is.
//
//   dart run tool/stability_lab.dart <folder with log.jsonl> [stillFrom stillTo movingFrom movingTo ...]
//
// The recording is made by a measuring build (`--dart-define=DOXORA_SCANNER_RECORD=true`)
// and holds, for each analysed frame, what the page finder answered and what the
// person was shown. Distances are in pixels of the 300 x 400 picture the finder
// looks at, so they read as "pixels of the preview at one third of its size".
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:document_app/core/image/geometry.dart';
import 'package:document_app/core/image/page_detector.dart';
import 'package:document_app/features/scanner/domain/corner_smoother.dart';
import 'package:document_app/features/scanner/domain/page_tracker.dart';

const _w = 300.0, _h = 400.0;

class _Frame {
  _Frame(this.at, this.detection, this.shownBefore);
  final Duration at;
  final PageDetection? detection;
  final Quad? shownBefore;
}

List<Pt> _px(Quad q) => [for (final p in q.points) (p.$1 * _w, p.$2 * _h)];

double _move(Quad a, Quad b) {
  final pa = _px(a), pb = _px(b);
  var worst = 0.0;
  for (var i = 0; i < 4; i++) {
    worst = math.max(worst, distance(pa[i], pb[i]));
  }
  return worst;
}

double _meanMove(Quad a, Quad b) {
  final pa = _px(a), pb = _px(b);
  var s = 0.0;
  for (var i = 0; i < 4; i++) {
    s += distance(pa[i], pb[i]);
  }
  return s / 4;
}

class _Metrics {
  _Metrics(this.name, this.shown, this.frames, this.raw);
  final String name;
  final List<Quad?> shown;
  final List<_Frame> frames;
  final List<Quad?> raw; // the confident raw answers, for tracking error

  String report(List<(double, double)> still, List<(double, double)> moving) {
    final b = StringBuffer('$name\n');
    var appear = 0, shownCount = 0;
    for (var i = 0; i < shown.length; i++) {
      if (shown[i] != null) shownCount++;
      if (i > 0 && (shown[i] == null) != (shown[i - 1] == null)) appear++;
    }
    final jumps = <double>[];
    for (var i = 1; i < shown.length; i++) {
      if (shown[i] != null && shown[i - 1] != null) {
        jumps.add(_move(shown[i]!, shown[i - 1]!));
      }
    }
    jumps.sort();
    b.writeln(
      '  frame shown on $shownCount of ${shown.length} analyses; appeared or vanished $appear times; '
      'jumps over 25 px: ${jumps.where((j) => j > 25).length}, largest ${jumps.isEmpty ? 0 : jumps.last.toStringAsFixed(0)} px',
    );
    for (final (from, to) in still) {
      b.writeln(
        '  STILL ${from.toStringAsFixed(0)}-${to.toStringAsFixed(0)} s: ${_still(from, to)}',
      );
    }
    for (final (from, to) in moving) {
      b.writeln(
        '  MOVING ${from.toStringAsFixed(0)}-${to.toStringAsFixed(0)} s: ${_moving(from, to)}',
      );
    }
    return b.toString();
  }

  List<int> _in(double from, double to) => [
    for (var i = 0; i < frames.length; i++)
      if (frames[i].at.inMilliseconds >= from * 1000 &&
          frames[i].at.inMilliseconds < to * 1000)
        i,
  ];

  String _still(double from, double to) {
    final idx = _in(from, to);
    final steps = <double>[];
    final hf = <double>[]; // deviation from the local average: the jitter
    for (var k = 1; k < idx.length; k++) {
      final a = shown[idx[k - 1]], c = shown[idx[k]];
      if (a != null && c != null) steps.add(_meanMove(a, c));
    }
    for (var k = 3; k < idx.length - 3; k++) {
      final q = shown[idx[k]];
      if (q == null) continue;
      final around = [for (var j = k - 3; j <= k + 3; j++) shown[idx[j]]];
      if (around.any((e) => e == null)) continue;
      for (var c = 0; c < 4; c++) {
        final p = _px(q)[c];
        final mx = around.map((e) => _px(e!)[c].$1).reduce((a, b) => a + b) / 7;
        final my = around.map((e) => _px(e!)[c].$2).reduce((a, b) => a + b) / 7;
        hf.add(math.sqrt(math.pow(p.$1 - mx, 2) + math.pow(p.$2 - my, 2)));
      }
    }
    if (steps.isEmpty) return 'no frame shown';
    steps.sort();
    final rms = hf.isEmpty
        ? 0.0
        : math.sqrt(hf.map((e) => e * e).reduce((a, b) => a + b) / hf.length);
    return 'step median ${steps[steps.length ~/ 2].toStringAsFixed(2)} px, p90 ${steps[(steps.length * 0.9).floor()].toStringAsFixed(2)} px, '
        'jitter (rms from local average) ${rms.toStringAsFixed(2)} px, shown on ${steps.length + 1} of ${idx.length}';
  }

  String _moving(double from, double to) {
    final idx = _in(from, to);
    final err = <double>[];
    final steps = <double>[];
    for (final i in idx) {
      final s = shown[i], r = raw[i];
      if (s != null && r != null) err.add(_meanMove(s, r));
    }
    for (var k = 1; k < idx.length; k++) {
      final a = shown[idx[k - 1]], c = shown[idx[k]];
      if (a != null && c != null) steps.add(_meanMove(a, c));
    }
    if (err.isEmpty) return 'no frame shown while the finder was confident';
    err.sort();
    steps.sort();
    return 'distance from the finder\'s own answer median ${err[err.length ~/ 2].toStringAsFixed(2)} px (p90 ${err[(err.length * 0.9).floor()].toStringAsFixed(2)}); '
        'step median ${steps.isEmpty ? 0 : steps[steps.length ~/ 2].toStringAsFixed(2)} px';
  }
}

List<_Frame> _load(String folder) {
  final out = <_Frame>[];
  for (final line in File('$folder/log.jsonl').readAsLinesSync()) {
    final j = jsonDecode(line) as Map<String, dynamic>;
    final raw = (j['raw'] as List?)
        ?.cast<num>()
        .map((e) => e.toDouble())
        .toList();
    final shown = (j['shown'] as List?)
        ?.cast<num>()
        .map((e) => e.toDouble())
        .toList();
    out.add(
      _Frame(
        Duration(milliseconds: j['t'] as int),
        raw == null
            ? null
            : PageDetection(
                corners: Quad.fromList(raw),
                confidence: (j['confidence'] as num).toDouble(),
                isConfident: j['confident'] as bool,
                method: j['method'] == 'region'
                    ? DetectionMethod.region
                    : DetectionMethod.lines,
                elapsed: Duration(microseconds: j['searchUs'] as int),
              ),
        shown == null ? null : Quad.fromList(shown),
      ),
    );
  }
  return out;
}

/// The frame logic that shipped in Phase B: ease toward each confident answer,
/// drop the frame 600 ms after the last one.
List<Quad?> _old(List<_Frame> frames) {
  final smoother = CornerSmoother();
  Quad? shown;
  var lastSeen = Duration.zero;
  final out = <Quad?>[];
  for (final f in frames) {
    final d = f.detection;
    if (d != null && d.isConfident) {
      lastSeen = f.at;
      shown = smoother.update(d.corners);
    } else if (shown != null &&
        f.at - lastSeen > const Duration(milliseconds: 600)) {
      smoother.reset();
      shown = null;
    }
    out.add(shown);
  }
  return out;
}

List<Quad?> _tracked(List<_Frame> frames, PageTracker tracker) => [
  for (final f in frames) tracker.update(f.detection, f.at)?.corners,
];

void _trace(List<_Frame> frames, double from, double to) {
  final tracker = PageTracker();
  for (final f in frames) {
    final out = tracker.update(f.detection, f.at);
    final s = f.at.inMilliseconds / 1000;
    if (s < from || s >= to) continue;
    final d = f.detection;
    final away = (d != null && out != null)
        ? _move(d.corners, out.corners).toStringAsFixed(0)
        : '-';
    stdout.writeln(
      '${s.toStringAsFixed(2)}s  raw: ${d == null ? 'none' : '${d.isConfident ? 'conf' : 'weak'} ${d.confidence.toStringAsFixed(2)} ${d.method.name}'.padRight(18)}  '
      'plausible ${d == null ? '-' : isPlausiblePage(d.corners)}  shown: ${out == null ? 'no frame' : '${out.phase.name} steady=${out.steady}'}  raw-from-shown $away px',
    );
  }
}

void main(List<String> args) {
  final frames = _load(args.first);
  if (args.length == 4 && args[1] == 'trace') {
    _trace(frames, double.parse(args[2]), double.parse(args[3]));
    return;
  }
  final still = <(double, double)>[], moving = <(double, double)>[];
  // Default windows: read from the arguments in pairs, "s" then "m" blocks.
  var target = still;
  for (final a in args.skip(1)) {
    if (a == 'still') {
      target = still;
    } else if (a == 'moving') {
      target = moving;
    } else {
      final p = a.split('-');
      target.add((double.parse(p[0]), double.parse(p[1])));
    }
  }
  final raw = [
    for (final f in frames)
      (f.detection != null && f.detection!.isConfident)
          ? f.detection!.corners
          : null,
  ];
  stdout.writeln(
    '${frames.length} analyses over ${frames.last.at.inSeconds} s',
  );
  stdout.writeln(
    _Metrics(
      'BEFORE (what was shown on the phone)',
      [for (final f in frames) f.shownBefore],
      frames,
      raw,
    ).report(still, moving),
  );
  stdout.writeln(
    _Metrics(
      'BEFORE replayed (old frame logic)',
      _old(frames),
      frames,
      raw,
    ).report(still, moving),
  );
  stdout.writeln(
    _Metrics(
      'AFTER (page tracker)',
      _tracked(frames, PageTracker()),
      frames,
      raw,
    ).report(still, moving),
  );
  stdout.writeln(
    '--- parameter sweep (still window jitter, moving error, vanishes)',
  );
  for (final minCutoff in [0.3, 0.5, 0.8]) {
    for (final beta in [6.0, 12.0, 25.0]) {
      final m = _Metrics(
        '',
        _tracked(frames, PageTracker(minCutoff: minCutoff, beta: beta)),
        frames,
        raw,
      );
      final r = m.report(still, moving).split('\n');
      stdout.writeln(
        'minCutoff $minCutoff beta $beta | ${r.where((l) => l.contains('STILL')).map((l) => l.trim().replaceAll(RegExp(r'shown on.*'), '')).join(' | ')}',
      );
      stdout.writeln(
        '    ${r.where((l) => l.contains('MOVING')).map((l) => l.trim()).join(' | ')}',
      );
    }
  }
}
