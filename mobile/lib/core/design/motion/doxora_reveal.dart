import 'package:document_app/core/design/extensions/doxora_motion.dart';
import 'package:document_app/core/design/tokens.g.dart';
import 'package:material_ui/material_ui.dart';

/// Shows and hides a bar or a line that is only sometimes there (a selection bar,
/// a progress line, a notice): it opens to its height while it fades in, and
/// closes the same way, instead of appearing and vanishing.
///
/// Give it the widget while it should be shown and null while it should not. On
/// the way out it keeps the last widget it was given, so there is something to
/// fade. With reduced motion it opens and closes at once.
class DoxoraReveal extends StatefulWidget {
  const DoxoraReveal({super.key, required this.child});

  /// What to show, or null when nothing should be.
  final Widget? child;

  @override
  State<DoxoraReveal> createState() => _DoxoraRevealState();
}

class _DoxoraRevealState extends State<DoxoraReveal>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    value: widget.child == null ? 0 : 1,
  );
  late final Animation<double> _curve = CurvedAnimation(
    parent: _controller,
    curve: DoxoraEasing.standard,
  );
  Widget? _shown;

  @override
  void initState() {
    super.initState();
    _shown = widget.child;
    _controller.addStatusListener((status) {
      if (status == AnimationStatus.dismissed && mounted && _shown != null) {
        setState(() => _shown = null);
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final motion = DoxoraMotionTheme.of(context);
    _controller
      ..duration = motion.base
      ..reverseDuration = motion.fast;
  }

  @override
  void didUpdateWidget(DoxoraReveal old) {
    super.didUpdateWidget(old);
    final child = widget.child;
    if (child != null) {
      _shown = child;
      _controller.forward();
    } else if (old.child != null) {
      _controller.reverse();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final shown = _shown;
    if (shown == null) return const SizedBox.shrink();
    return SizeTransition(
      sizeFactor: _curve,
      alignment: AlignmentDirectional.topCenter,
      child: FadeTransition(
        opacity: _curve,
        alwaysIncludeSemantics: true,
        child: shown,
      ),
    );
  }
}
