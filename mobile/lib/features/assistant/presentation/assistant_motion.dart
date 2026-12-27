import 'dart:math' as math;

import 'package:document_app/core/design/motion/doxora_ambient.dart';
import 'package:material_ui/material_ui.dart';

/// Three dots that rise and fall one after the other: the assistant is writing.
class AssistantTypingDots extends StatelessWidget {
  const AssistantTypingDots({super.key, required this.color, this.size = 8});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final moving = DoxoraAmbient.allowed(context);
    return DoxoraLoop(
      period: const Duration(milliseconds: 1250),
      builder: (context, t, _) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < 3; i++) ...[
            if (i > 0) SizedBox(width: size * 0.7),
            _dot(moving ? (t - i * 0.16) % 1.0 : 0.5, moving),
          ],
        ],
      ),
    );
  }

  Widget _dot(double phase, bool moving) {
    // One bounce in the first 55% of its turn, then rest.
    final bounce = moving && phase < 0.55
        ? math.sin(phase / 0.55 * math.pi)
        : 0.0;
    return Transform.translate(
      offset: Offset(0, -size * 0.75 * bounce),
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: color.withValues(alpha: moving ? 0.45 + 0.55 * bounce : 0.7),
        ),
      ),
    );
  }
}
