import 'package:material_ui/material_ui.dart';

/// Whether the motion that never ends (a breathing robot, typing dots, the shine
/// of a bar) may run.
///
/// It may not when the person turned animations off in the phone, and not in the
/// tests of whole screens, where `pumpAndSettle` waits for every animation to
/// end and an endless one never does. The tests of the motion itself switch it
/// back on. Endless motion also stops by itself when its screen is covered or the
/// app is in the background, because it runs on the tickers of its own `State`,
/// which Flutter mutes then (`TickerMode`).
abstract final class DoxoraAmbient {
  static bool _enabled = true;

  /// Whether endless motion is switched on at all. It is on in the app.
  static bool get enabled => _enabled;

  /// The switch the tests use.
  @visibleForTesting
  static set enabled(bool value) => _enabled = value;

  /// Whether endless motion may run in [context].
  static bool allowed(BuildContext context) =>
      enabled && !MediaQuery.disableAnimationsOf(context);
}

/// A loop from 0 to 1 that repeats for ever: the one way the app makes endless
/// motion. It runs only when [DoxoraAmbient.allowed]; otherwise it rests at
/// [rest] (a pose that still tells the state) and costs nothing.
class DoxoraLoop extends StatefulWidget {
  const DoxoraLoop({
    super.key,
    required this.period,
    required this.builder,
    this.rest = 0.3,
    this.child,
  });

  final Duration period;

  /// The value shown when the motion is off.
  final double rest;

  /// Builds the frame for [t] (0 to 1). [child] is built once and passed in.
  final Widget Function(BuildContext context, double t, Widget? child) builder;

  final Widget? child;

  @override
  State<DoxoraLoop> createState() => _DoxoraLoopState();
}

class _DoxoraLoopState extends State<DoxoraLoop>
    with SingleTickerProviderStateMixin {
  late final AnimationController _loop = AnimationController(
    vsync: this,
    duration: widget.period,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (DoxoraAmbient.allowed(context)) {
      if (!_loop.isAnimating) _loop.repeat();
    } else {
      _loop
        ..stop()
        ..value = widget.rest;
    }
  }

  @override
  void dispose() {
    _loop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _loop,
    child: widget.child,
    builder: (context, child) => widget.builder(context, _loop.value, child),
  );
}
