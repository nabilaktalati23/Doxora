import 'dart:collection';

import 'package:flutter/foundation.dart';

/// Whether the scanner prints its measurements to the log every few seconds.
/// Off in every normal build; turned on for a measuring build with
/// `--dart-define=DOXORA_SCANNER_STATS=true`.
const bool scannerStatsLogged = bool.fromEnvironment('DOXORA_SCANNER_STATS');

/// What the live scanner measures about itself: how often it analyses a frame,
/// how long the analysis takes, how long the shutter takes. Cheap enough to keep
/// always; it is only printed in a measuring build.
class ScannerStats {
  ScannerStats({this.window = 120});

  /// How many of the latest analyses the medians are taken over.
  final int window;

  final Queue<int> _searchMicros = Queue();
  final Queue<int> _prepareMicros = Queue();
  final List<int> _shutterMillis = [];
  final List<int> _saveMillis = [];
  int analysed = 0;
  int found = 0;
  final Stopwatch _clock = Stopwatch();

  /// Records one analysed frame.
  void analysis({
    required Duration prepare,
    required Duration search,
    required bool pageFound,
  }) {
    if (!_clock.isRunning) _clock.start();
    analysed++;
    if (pageFound) found++;
    _push(_searchMicros, search.inMicroseconds);
    _push(_prepareMicros, prepare.inMicroseconds);
  }

  void shutter(Duration took) => _shutterMillis.add(took.inMilliseconds);

  /// How long saving a capture as a page took (after the shutter).
  void saved(Duration took) => _saveMillis.add(took.inMilliseconds);

  void _push(Queue<int> q, int v) {
    q.addLast(v);
    if (q.length > window) q.removeFirst();
  }

  static double _median(Iterable<int> values) {
    if (values.isEmpty) return 0;
    final s = values.toList()..sort();
    return s[s.length ~/ 2] / 1000;
  }

  double get searchMedianMs => _median(_searchMicros);
  double get prepareMedianMs => _median(_prepareMicros);
  double get searchWorstMs => _searchMicros.isEmpty
      ? 0
      : _searchMicros.reduce((a, b) => a > b ? a : b) / 1000;

  /// Analyses per second since the first one.
  double get analysesPerSecond {
    final s = _clock.elapsedMilliseconds / 1000;
    return s <= 0 ? 0 : analysed / s;
  }

  List<int> get shutterMillis => List.unmodifiable(_shutterMillis);
  List<int> get saveMillis => List.unmodifiable(_saveMillis);

  String summary() =>
      'analysed $analysed (${analysesPerSecond.toStringAsFixed(1)}/s), '
      'page seen in $found; search median ${searchMedianMs.toStringAsFixed(1)} ms '
      '(worst ${searchWorstMs.toStringAsFixed(1)}), prepare median '
      '${prepareMedianMs.toStringAsFixed(1)} ms; shutter ms $_shutterMillis, save ms $_saveMillis';

  /// Prints [summary] if the build is a measuring one.
  void log() {
    if (scannerStatsLogged) debugPrint('DOXORA_SCANNER ${summary()}');
  }
}
