import 'package:document_app/core/design/extensions/doxora_motion.dart';
import 'package:document_app/core/design/tokens.g.dart';
import 'package:material_ui/material_ui.dart';

/// The pages of the tabs, one on top and the others kept: a tab is built the
/// first time it is shown and then stays alive (its scroll position, its
/// search text), only hidden, and its animations pause while it is hidden.
///
/// Showing another tab fades it in over `motion.base` on the `enter` curve.
/// Only opacity moves, and with reduced motion the duration is zero, so the
/// tab simply appears.
class ShellTabStack extends StatefulWidget {
  const ShellTabStack({super.key, required this.index, required this.builders});

  final int index;
  final List<WidgetBuilder> builders;

  @override
  State<ShellTabStack> createState() => _ShellTabStackState();
}

class _ShellTabStackState extends State<ShellTabStack>
    with SingleTickerProviderStateMixin {
  late final AnimationController _fade = AnimationController(
    vsync: this,
    value: 1,
  );
  late final Animation<double> _opacity = CurvedAnimation(
    parent: _fade,
    curve: DoxoraEasing.enter,
  );
  late final Set<int> _built = {widget.index};

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _fade.duration = DoxoraMotionTheme.of(context).base;
  }

  @override
  void didUpdateWidget(ShellTabStack old) {
    super.didUpdateWidget(old);
    if (old.index == widget.index) return;
    _built.add(widget.index);
    if (_fade.duration == Duration.zero) {
      _fade.value = 1;
    } else {
      _fade.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _fade.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        for (var i = 0; i < widget.builders.length; i++)
          if (_built.contains(i))
            Offstage(
              key: ValueKey(i),
              offstage: i != widget.index,
              child: TickerMode(
                enabled: i == widget.index,
                child: FadeTransition(
                  opacity: i == widget.index
                      ? _opacity
                      : const AlwaysStoppedAnimation(1),
                  child: widget.builders[i](context),
                ),
              ),
            ),
      ],
    );
  }
}
