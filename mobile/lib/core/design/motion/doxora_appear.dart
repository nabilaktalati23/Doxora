import 'dart:math' as math;

import 'package:document_app/core/design/extensions/doxora_motion.dart';
import 'package:flutter/scheduler.dart' show SchedulerBinding;
import 'package:material_ui/material_ui.dart';

/// Brings its child in: it fades up, rises a little and settles. It plays once,
/// when the widget is first built.
///
/// For a row of things, give each its [index]: they come in one after another,
/// [DoxoraMotion.stagger] apart, and the ones past `staggerMaxItems` come in
/// together with the last, so a long list never takes long. [delay] adds a wait of
/// its own. With reduced motion, or when [animate] is false, the child is simply
/// there from the first frame.
///
/// Whether it plays is decided once, when it is first built; a later change of
/// [animate] does not stop it half way.
class DoxoraAppear extends StatefulWidget {
  const DoxoraAppear({
    super.key,
    required this.child,
    this.index,
    this.delay = Duration.zero,
    this.rise = 14,
    this.scaleFrom = 0.985,
    this.duration,
    this.animate = true,
  });

  final Widget child;

  /// The place in a staggered row (0 is first). Null means not staggered.
  final int? index;
  final Duration delay;

  /// How far (dp) it rises while it comes in.
  final double rise;

  /// The size it starts at.
  final double scaleFrom;

  /// The length of the move itself (the `moderate` token by default).
  final Duration? duration;

  /// False for a child that must not play (it was already shown).
  final bool animate;

  @override
  State<DoxoraAppear> createState() => _DoxoraAppearState();
}

class _DoxoraAppearState extends State<DoxoraAppear>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(vsync: this);
  late Animation<double> _t = const AlwaysStoppedAnimation<double>(1);
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final motion = DoxoraMotionTheme.of(context);
    if (!widget.animate || motion.reduced) {
      _controller.value = 1;
      return;
    }
    final stagger = widget.index == null
        ? Duration.zero
        : motion.stagger * math.min(widget.index!, motion.staggerMaxItems);
    final wait = widget.delay + stagger;
    final move = widget.duration ?? motion.moderate;
    final total = wait + move;
    _controller.duration = total;
    _t = CurvedAnimation(
      parent: _controller,
      curve: Interval(
        wait.inMicroseconds / total.inMicroseconds,
        1,
        curve: motion.enter,
      ),
    );
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: _t,
    // The words of a thing are there for a screen reader from the first frame,
    // even while it is still faint.
    alwaysIncludeSemantics: true,
    child: AnimatedBuilder(
      animation: _t,
      child: widget.child,
      builder: (context, child) {
        final v = _t.value;
        return Transform.translate(
          offset: Offset(0, widget.rise * (1 - v)),
          child: Transform.scale(
            scale: widget.scaleFrom + (1 - widget.scaleFrom) * v,
            child: child,
          ),
        );
      },
    ),
  );
}

/// Remembers which things of a list have already come in, so that a long list
/// plays its entrance once, at the start, and never again when it is scrolled.
///
/// A screen calls [begin] each time it builds its list, and asks [claim] for each
/// item it builds. The items built in that same frame that were not seen before
/// get their place in the entrance (0, 1, 2 ...); anything built later (scrolled
/// into view) or seen before gets null, and is simply there. A new item (an undo,
/// an import) is unseen, so it comes in when it appears.
class DoxoraEntranceLedger {
  final Set<Object> _seen = <Object>{};
  int _next = 0;
  bool _open = false;

  /// Opens a wave: the unseen items built in this frame will enter in turn.
  ///
  /// With [present], the items the list holds now, whatever it forgot of the ones
  /// that are no longer in it: a document that was removed or filtered out comes
  /// in again, with the entrance, when it returns.
  void begin({Iterable<Object>? present}) {
    if (present != null) _seen.retainAll(present.toSet());
    _next = 0;
    _open = true;
    SchedulerBinding.instance.addPostFrameCallback((_) => _open = false);
  }

  /// The place of [id] in the entrance, or null if it must not play.
  int? claim(Object id) {
    if (!_seen.add(id)) return null;
    return _open ? _next++ : null;
  }

  /// Forgets everything, so that the next build plays the entrance again (a
  /// different layout of the same items).
  void reset() => _seen.clear();
}
