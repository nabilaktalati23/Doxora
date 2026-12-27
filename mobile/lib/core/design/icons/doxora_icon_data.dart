import 'dart:typed_data' show Float64List;
import 'dart:ui' show Offset, Path, PathMetric;

/// How the inside of a shape of an icon is painted.
enum DoxoraIconFill {
  /// Not filled: only the outline, if it has one.
  none,

  /// Filled with the icon colour. Used for dots and solid shapes.
  solid,

  /// Filled with the icon colour at a fraction of its opacity, and only when
  /// the icon is active (a selected tab, for example). Empty otherwise.
  tonal,
}

/// One shape of an icon, in the 24 by 24 grid of the icon set.
///
/// Everything not set here is the style of the icon set itself, read from the
/// design files: the stroke width, the round caps and joins (`DoxoraIconStyle`
/// in the generated file).
final class DoxoraIconShape {
  DoxoraIconShape(
    this.path, {
    this.fill = DoxoraIconFill.none,
    this.stroke = true,
    this.strokeWidth,
    this.flatEnds = false,
    this.dash,
  });

  /// The outline, in grid units.
  final Path path;

  final DoxoraIconFill fill;

  /// Whether the outline is drawn.
  final bool stroke;

  /// The stroke width in grid units, or null for the width of the icon set.
  final double? strokeWidth;

  /// Whether the ends of the stroke are flat instead of round.
  final bool flatEnds;

  /// A dash pattern, in grid units: how long to draw, then how long to skip.
  final (double, double)? dash;

  /// The outline cut into dashes, or the outline itself without a [dash].
  /// Computed once, the first time it is needed.
  late final Path outline = dash == null ? path : _dashed(path, dash!);

  /// Path metrics measure curves coarsely at the size of the grid, so the
  /// dashes are cut on a larger copy of the path and scaled back.
  static const double _accuracy = 32;

  static Path _dashed(Path path, (double, double) pattern) {
    final (on, off) = pattern;
    final larger = path.transform(_scaling(_accuracy));
    final dashed = Path();
    for (final PathMetric contour in larger.computeMetrics()) {
      final dash = on * _accuracy;
      final step = (on + off) * _accuracy;
      var from = 0.0;
      while (from < contour.length) {
        final to = (from + dash).clamp(0.0, contour.length).toDouble();
        dashed.addPath(contour.extractPath(from, to), Offset.zero);
        from += step;
      }
    }
    return dashed.transform(_scaling(1 / _accuracy));
  }

  static Float64List _scaling(double factor) => Float64List.fromList(<double>[
    factor, 0, 0, 0, //
    0, factor, 0, 0, //
    0, 0, 1, 0, //
    0, 0, 0, 1,
  ]);
}

/// An icon of the Doxora set: a name and the shapes that draw it.
///
/// The shapes are built the first time the icon is drawn. The icons are in
/// the generated `DoxoraIcons`.
final class DoxoraIconData {
  DoxoraIconData(
    this.name,
    List<DoxoraIconShape> Function() shapes, {
    this.mirrorsInRtl = false,
  }) : _build = shapes;

  /// The name in the design files, such as `scan` or `checkCircle`.
  final String name;

  /// Whether the icon points along the reading direction (an arrow, a
  /// chevron), so that it is mirrored in right-to-left text.
  final bool mirrorsInRtl;

  final List<DoxoraIconShape> Function() _build;

  late final List<DoxoraIconShape> shapes = _build();

  @override
  String toString() => 'DoxoraIconData($name)';
}
