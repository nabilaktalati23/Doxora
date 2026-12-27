import 'package:document_app/core/design/icons/doxora_icon_data.dart';
import 'package:document_app/core/design/icons/icons.g.dart';
import 'package:document_app/core/design/tokens.g.dart';
import 'package:material_ui/material_ui.dart';

/// An icon of the Doxora set: `DoxoraIcon(DoxoraIcons.scan)`.
///
/// It is drawn from the shapes of the approved design, on the 24 by 24 grid,
/// scaled to [size] together with its stroke. Without arguments it takes the
/// size and the colour of the [IconTheme] above it, as a Material icon does:
/// the theme gives 24 dp and the text colour.
///
/// * [active] fills the shapes the design marks for it (a selected tab) with
///   the icon colour at a fraction of its opacity.
/// * [mirrorInRtl] mirrors the icon in right-to-left text. Left unset, only
///   the icons that point along the reading direction (an arrow, a chevron)
///   are mirrored.
/// * [semanticLabel] is what a screen reader says. Without it the icon is
///   decoration and a screen reader skips it, so pair a bare icon with text.
class DoxoraIcon extends StatelessWidget {
  const DoxoraIcon(
    this.icon, {
    super.key,
    this.size,
    this.color,
    this.active = false,
    this.mirrorInRtl,
    this.semanticLabel,
  });

  final DoxoraIconData icon;

  /// The side of the square, in dp. Default: the [IconTheme] size.
  final double? size;

  /// The colour. Default: the [IconTheme] colour.
  final Color? color;

  final bool active;
  final bool? mirrorInRtl;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final theme = IconTheme.of(context);
    final side = size ?? theme.size ?? DoxoraSizes.icon;
    final base =
        color ?? theme.color ?? Theme.of(context).colorScheme.onSurface;
    final colour = base.withValues(alpha: base.a * (theme.opacity ?? 1));
    final mirror =
        (mirrorInRtl ?? icon.mirrorsInRtl) &&
        Directionality.of(context) == TextDirection.rtl;

    final painted = SizedBox.square(
      dimension: side,
      child: CustomPaint(
        painter: _DoxoraIconPainter(
          icon: icon,
          color: colour,
          active: active,
          mirror: mirror,
        ),
      ),
    );
    if (semanticLabel == null) return painted;
    return Semantics(label: semanticLabel, image: true, child: painted);
  }
}

class _DoxoraIconPainter extends CustomPainter {
  const _DoxoraIconPainter({
    required this.icon,
    required this.color,
    required this.active,
    required this.mirror,
  });

  final DoxoraIconData icon;
  final Color color;
  final bool active;
  final bool mirror;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    if (mirror) {
      canvas.translate(size.width, 0);
      canvas.scale(-1, 1);
    }
    canvas.scale(size.width / DoxoraIconStyle.grid);

    for (final shape in icon.shapes) {
      // As in the design, a shape is filled first, then outlined.
      final filled =
          shape.fill == DoxoraIconFill.solid ||
          (shape.fill == DoxoraIconFill.tonal && active);
      if (filled) {
        final fill = shape.fill == DoxoraIconFill.tonal
            ? color.withValues(alpha: color.a * DoxoraIconStyle.tonalOpacity)
            : color;
        canvas.drawPath(
          shape.path,
          Paint()
            ..style = PaintingStyle.fill
            ..color = fill,
        );
      }
      if (shape.stroke) {
        canvas.drawPath(
          shape.outline,
          Paint()
            ..style = PaintingStyle.stroke
            ..color = color
            ..strokeWidth = shape.strokeWidth ?? DoxoraIconStyle.strokeWidth
            ..strokeCap = shape.flatEnds ? StrokeCap.butt : StrokeCap.round
            ..strokeJoin = StrokeJoin.round,
        );
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_DoxoraIconPainter old) =>
      old.icon != icon ||
      old.color != color ||
      old.active != active ||
      old.mirror != mirror;
}
