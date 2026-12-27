import 'package:document_app/core/design/components/doxora_button.dart';
import 'package:document_app/core/design/extensions/doxora_colors.dart';
import 'package:document_app/core/design/extensions/doxora_motion.dart';
import 'package:document_app/core/design/extensions/doxora_text.dart';
import 'package:document_app/core/design/motion/doxora_ambient.dart';
import 'package:document_app/core/design/tokens.g.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

/// Honest progress for work that can be counted: a line of text ("Processing
/// page 3 of 12"), an optional Cancel at the end, and a bar under them that
/// moves to each new value in the base duration.
///
/// [value] is the share done, from 0 to 1; anything outside is clamped and a
/// value that is not a number counts as 0. With no [value] (the work cannot say
/// how far it is) a light runs along the bar instead, and no percentage is
/// spoken. While the bar is moving a soft shine crosses its fill, so that it is
/// plainly alive; the shine, like the running light, stops with reduced motion.
/// With reduced motion the bar jumps but still shows every value. The bar fills
/// from the start of the reading direction, so it grows from the right in
/// Arabic. A screen reader hears the [label] and the percentage in the language
/// of the app.
///
/// [label] and [cancelLabel] come from the caller. Without [onCancel] there is
/// no Cancel.
class DoxoraProgress extends StatelessWidget {
  const DoxoraProgress({
    super.key,
    this.value,
    required this.label,
    this.cancelLabel,
    this.onCancel,
  }) : assert(
         (cancelLabel == null) == (onCancel == null),
         'Cancel needs both a label and an action.',
       );

  /// The share done, 0 to 1, or null when it cannot be told.
  final double? value;
  final String label;
  final String? cancelLabel;
  final VoidCallback? onCancel;

  double? get _share {
    final v = value;
    if (v == null) return null;
    return v.isNaN ? 0 : v.clamp(0.0, 1.0);
  }

  @override
  Widget build(BuildContext context) {
    final colors = DoxoraColorsTheme.of(context);
    final styles = DoxoraTextTheme.of(context);
    final motion = DoxoraMotionTheme.of(context);
    final share = _share;
    final percent = share == null
        ? null
        : NumberFormat.percentPattern(
            Localizations.localeOf(context).toString(),
          ).format(share);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Semantics(
                container: true,
                label: label,
                value: percent,
                excludeSemantics: true,
                child: Text(
                  label,
                  style: styles.body.copyWith(color: colors.textPrimary),
                ),
              ),
            ),
            if (onCancel != null)
              DoxoraButton(
                label: cancelLabel!,
                kind: DoxoraButtonKind.text,
                size: DoxoraButtonSize.small,
                onPressed: onCancel,
              ),
          ],
        ),
        const SizedBox(height: DoxoraSpacing.s2),
        ExcludeSemantics(
          child: Container(
            height: DoxoraSizes.progressTrack,
            decoration: BoxDecoration(
              color: colors.bgSurfaceStrong,
              borderRadius: BorderRadius.circular(DoxoraRadius.full),
            ),
            clipBehavior: Clip.antiAlias,
            child: share == null
                ? _Runner(colors: colors)
                : TweenAnimationBuilder<double>(
                    tween: Tween<double>(end: share),
                    duration: motion.base,
                    curve: motion.standard,
                    builder: (context, shown, _) => Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: FractionallySizedBox(
                        widthFactor: shown,
                        heightFactor: 1,
                        child: _Fill(colors: colors, shine: shown < 1),
                      ),
                    ),
                  ),
          ),
        ),
      ],
    );
  }
}

/// The filled part of the bar: the brand colour, and while the work goes on a
/// soft light that crosses it (only where endless motion is allowed).
class _Fill extends StatelessWidget {
  const _Fill({required this.colors, required this.shine});

  final DoxoraColorSet colors;
  final bool shine;

  @override
  Widget build(BuildContext context) {
    final base = DecoratedBox(
      decoration: BoxDecoration(
        color: colors.brandPrimary,
        borderRadius: BorderRadius.circular(DoxoraRadius.full),
      ),
    );
    if (!shine || !DoxoraAmbient.allowed(context)) return base;
    return Stack(
      fit: StackFit.expand,
      children: [
        base,
        DoxoraLoop(
          period: DoxoraTiming.pulsePeriod * 1.5,
          builder: (context, t, _) => DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: AlignmentDirectional(-1.6 + 3.2 * t, 0),
                end: AlignmentDirectional(-0.6 + 3.2 * t, 0),
                colors: [
                  colors.brandOnHero.withValues(alpha: 0),
                  colors.brandOnHero.withValues(alpha: 0.32),
                  colors.brandOnHero.withValues(alpha: 0),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// The bar of work whose length is not known: a piece of the brand colour runs
/// from one end to the other. With reduced motion (or where endless motion is
/// off) the piece stands at the start.
class _Runner extends StatelessWidget {
  const _Runner({required this.colors});

  final DoxoraColorSet colors;

  /// The share of the bar the running piece takes.
  static const double _width = 0.38;

  @override
  Widget build(BuildContext context) {
    final piece = FractionallySizedBox(
      widthFactor: _width,
      heightFactor: 1,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.brandPrimary,
          borderRadius: BorderRadius.circular(DoxoraRadius.full),
        ),
      ),
    );
    if (!DoxoraAmbient.allowed(context)) {
      return Align(alignment: AlignmentDirectional.centerStart, child: piece);
    }
    return DoxoraLoop(
      period: DoxoraTiming.pulsePeriod * 1.25,
      builder: (context, t, _) {
        // From just off the start to just off the end.
        final x = -1 + 2 * ((t * (1 + _width)) - _width / 2) / (1 - _width);
        return Align(
          alignment: AlignmentDirectional(x.clamp(-1.0, 1.0), 0),
          child: piece,
        );
      },
    );
  }
}
