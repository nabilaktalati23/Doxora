import 'dart:math' as math;

import 'package:document_app/core/design/extensions/doxora_colors.dart';
import 'package:document_app/core/design/extensions/doxora_motion.dart';
import 'package:document_app/core/design/tokens.g.dart';
import 'package:material_ui/material_ui.dart';

/// Quiet placeholders for a list that is loading: grey shapes that breathe three
/// times and then keep still. [child] is made of [DoxoraSkeletonBox]es (or
/// of [DoxoraSkeletonRow]s, or is a [DoxoraSkeletonList]).
///
/// The shapes fade between 55% and 100% opacity, 1.2 s up and 1.2 s down, three
/// times, and end at 100%: seven seconds at most, then nothing moves, which
/// costs no battery. There is no sweep of light across them. With reduced
/// motion they do not move at all, and while the screen is not showing (another
/// tab, another route) the animation stops by itself.
///
/// A screen reader hears [semanticLabel] ("Loading") once instead of the
/// shapes. The word comes from the caller.
class DoxoraSkeleton extends StatefulWidget {
  const DoxoraSkeleton({
    super.key,
    required this.semanticLabel,
    required this.child,
  });

  final String semanticLabel;
  final Widget child;

  @override
  State<DoxoraSkeleton> createState() => _DoxoraSkeletonState();
}

class _DoxoraSkeletonState extends State<DoxoraSkeleton>
    with SingleTickerProviderStateMixin {
  AnimationController? _controller;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final motion = DoxoraMotionTheme.of(context);
    if (motion.reduced) {
      _controller?.dispose();
      _controller = null;
    } else {
      // 1.2 s a half pulse, and a pulse is up and down: three pulses end on
      // their fifth half, at full opacity.
      _controller ??= AnimationController(
        vsync: this,
        duration: motion.pulsePeriod * (2 * motion.skeletonPulses - 1),
      )..forward();
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    final motion = DoxoraMotionTheme.of(context);
    return Semantics(
      label: widget.semanticLabel,
      liveRegion: true,
      excludeSemantics: true,
      child: controller == null
          ? widget.child
          : FadeTransition(
              opacity: controller.drive(
                _Pulse(halves: 2 * motion.skeletonPulses - 1),
              ),
              child: widget.child,
            ),
    );
  }
}

/// The opacity over the whole run: [halves] half pulses between the token
/// minimum and 1, the first one rising from the minimum.
class _Pulse extends Animatable<double> {
  const _Pulse({required this.halves});

  final int halves;

  @override
  double transform(double t) {
    final half = t * halves;
    final rise = 0.5 - 0.5 * math.cos(math.pi * half);
    return DoxoraStateLayer.skeletonPulseMin +
        (1 - DoxoraStateLayer.skeletonPulseMin) * rise;
  }
}

/// One grey shape of a skeleton, on the strong surface colour.
class DoxoraSkeletonBox extends StatelessWidget {
  const DoxoraSkeletonBox({
    super.key,
    this.width,
    this.height,
    this.radius = DoxoraRadius.xs,
  });

  /// Null fills the width it is given.
  final double? width;
  final double? height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final colors = DoxoraColorsTheme.of(context);
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: colors.bgSurfaceStrong,
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}

/// The shape of a document row (see `DoxoraDocumentRow`): the 48 by 64 dp
/// thumbnail, a title line and a line of facts, in a row 80 dp tall. Put it in
/// a [DoxoraSkeleton].
class DoxoraSkeletonRow extends StatelessWidget {
  const DoxoraSkeletonRow({super.key});

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: DoxoraSizes.listRow),
      child: const Padding(
        padding: EdgeInsets.symmetric(horizontal: DoxoraSpacing.s4),
        child: Row(
          children: [
            DoxoraSkeletonBox(
              width: DoxoraSizes.docThumbW,
              height: DoxoraSizes.docThumbH,
            ),
            SizedBox(width: DoxoraSizes.listGap),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  FractionallySizedBox(
                    widthFactor: DoxoraSizes.skeletonTitleShare,
                    child: DoxoraSkeletonBox(height: DoxoraSpacing.s3),
                  ),
                  SizedBox(height: DoxoraSpacing.s2),
                  FractionallySizedBox(
                    widthFactor: DoxoraSizes.skeletonMetaShare,
                    child: DoxoraSkeletonBox(height: DoxoraSpacing.s2),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// [count] skeleton rows that breathe together, for a list that is loading.
class DoxoraSkeletonList extends StatelessWidget {
  const DoxoraSkeletonList({
    super.key,
    required this.semanticLabel,
    this.count = 5,
  });

  final String semanticLabel;
  final int count;

  @override
  Widget build(BuildContext context) {
    return DoxoraSkeleton(
      semanticLabel: semanticLabel,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [for (var i = 0; i < count; i++) const DoxoraSkeletonRow()],
      ),
    );
  }
}
