import 'package:document_app/core/design/extensions/doxora_motion.dart';
import 'package:flutter/gestures.dart' show kTouchSlop;
import 'package:material_ui/material_ui.dart';

/// Press feedback for anything that can be tapped: the child scales down a
/// little while a finger is on it and settles back when the finger leaves.
///
/// Wrap a button, a row or a card. The scale is [DoxoraMotion.pressScale],
/// reached in `fast` with the `standard` curve; on release it settles back in
/// `base` with the `settle` curve. All of these come from the token file. The
/// colour of the press (the 12% state layer) and the ripple are not drawn here:
/// they belong to the Material ink of the child.
///
/// It listens to raw pointer events, so it never competes with the child's
/// own taps, long presses or drags: the child behaves exactly as without it.
/// The scale lets go if the finger moves further than a tap allows, as a
/// scroll would. It only transforms the child, so layout never changes.
///
/// With reduced motion (`MediaQuery.disableAnimations`) there is no scale, and
/// only the state layer remains. The widgets stay the same in every case, so
/// toggling [enabled] or the setting never rebuilds the child.
class DoxoraPressFeedback extends StatefulWidget {
  const DoxoraPressFeedback({
    super.key,
    required this.child,
    this.enabled = true,
  });

  final Widget child;

  /// Whether the child reacts to a press. A disabled button should not.
  final bool enabled;

  @override
  State<DoxoraPressFeedback> createState() => _DoxoraPressFeedbackState();
}

class _DoxoraPressFeedbackState extends State<DoxoraPressFeedback> {
  int? _pointer;
  Offset? _origin;
  bool _pressed = false;

  void _down(PointerDownEvent event) {
    if (_pointer != null) return;
    _pointer = event.pointer;
    _origin = event.position;
    setState(() => _pressed = true);
  }

  void _move(PointerMoveEvent event) {
    if (event.pointer != _pointer) return;
    if ((event.position - _origin!).distance > kTouchSlop) _letGo();
  }

  void _end(PointerEvent event) {
    if (event.pointer == _pointer) _letGo();
  }

  void _letGo() {
    _pointer = null;
    _origin = null;
    if (_pressed) setState(() => _pressed = false);
  }

  @override
  Widget build(BuildContext context) {
    final motion = DoxoraMotionTheme.of(context);
    final scaled = widget.enabled && !motion.reduced && _pressed;
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: widget.enabled ? _down : null,
      onPointerMove: _move,
      onPointerUp: _end,
      onPointerCancel: _end,
      child: AnimatedScale(
        scale: scaled ? motion.pressScale : 1,
        duration: _pressed ? motion.fast : motion.base,
        curve: _pressed ? motion.standard : motion.settle,
        child: widget.child,
      ),
    );
  }
}
