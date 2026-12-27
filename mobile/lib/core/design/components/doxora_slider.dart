import 'dart:math' as math;

import 'package:document_app/core/design/extensions/doxora_colors.dart';
import 'package:document_app/core/design/extensions/doxora_text.dart';
import 'package:document_app/core/design/tokens.g.dart';
import 'package:material_ui/material_ui.dart';

/// The thumb of the design's slider: a Petrol disc with a ring in the colour of
/// the screen around it, and the raised shadow under both.
///
/// It is the thumb of the slider theme (`DoxoraComponentThemes.slider`), so
/// every Material `Slider` in the app wears it.
class DoxoraSliderThumbShape extends SliderComponentShape {
  const DoxoraSliderThumbShape({
    required this.ringColor,
    required this.shadows,
  });

  /// The colour of the screen behind the slider.
  final Color ringColor;

  /// The shadows drawn under the ring.
  final List<BoxShadow> shadows;

  static const double _radius = DoxoraSizes.sliderThumb / 2;
  static const double _ringRadius = _radius + DoxoraSizes.sliderThumbRing;

  @override
  Size getPreferredSize(bool isEnabled, bool isDiscrete) =>
      const Size.square(_ringRadius * 2);

  @override
  void paint(
    PaintingContext context,
    Offset center, {
    required Animation<double> activationAnimation,
    required Animation<double> enableAnimation,
    required bool isDiscrete,
    required TextPainter labelPainter,
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required TextDirection textDirection,
    required double value,
    required double textScaleFactor,
    required Size sizeWithOverflow,
  }) {
    final canvas = context.canvas;
    for (final shadow in shadows) {
      canvas.drawCircle(
        center + shadow.offset,
        _ringRadius + shadow.spreadRadius,
        shadow.toPaint(),
      );
    }
    canvas
      ..drawCircle(center, _ringRadius, Paint()..color = ringColor)
      ..drawCircle(
        center,
        _radius,
        Paint()
          ..color = ColorTween(
            begin: sliderTheme.disabledThumbColor,
            end: sliderTheme.thumbColor,
          ).evaluate(enableAnimation)!,
      );
  }
}

/// The track of the design's slider: 4 dp tall, filled and empty alike.
///
/// Material draws the filled part 2 dp taller than the empty part; the design
/// keeps one thickness, so that extra height is taken away.
class DoxoraSliderTrackShape extends RoundedRectSliderTrackShape {
  const DoxoraSliderTrackShape();

  @override
  void paint(
    PaintingContext context,
    Offset offset, {
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required Animation<double> enableAnimation,
    required TextDirection textDirection,
    required Offset thumbCenter,
    Offset? secondaryOffset,
    bool isDiscrete = false,
    bool isEnabled = false,
    double additionalActiveTrackHeight = 2,
  }) {
    super.paint(
      context,
      offset,
      parentBox: parentBox,
      sliderTheme: sliderTheme,
      enableAnimation: enableAnimation,
      textDirection: textDirection,
      thumbCenter: thumbCenter,
      secondaryOffset: secondaryOffset,
      isDiscrete: isDiscrete,
      isEnabled: isEnabled,
      additionalActiveTrackHeight: 0,
    );
  }
}

/// A slider with its label and its value, as in the design: the label on one
/// side, the track in the middle, the value on the other.
///
/// Both sides are at least as wide as the design's, and grow with the text, so
/// a longer word in Turkish or Arabic pushes the track rather than being cut.
/// The slider follows the reading direction: in right-to-left it fills from the
/// right.
class DoxoraSliderRow extends StatelessWidget {
  /// The most of the row a label may take before it wraps.
  static const double _labelShare = 1 / 3;

  const DoxoraSliderRow({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.valueLabel,
    this.min = 0,
    this.max = 1,
    this.divisions,
    this.onChangeEnd,
  });

  final String label;
  final double value;

  /// Null disables the slider.
  final ValueChanged<double>? onChanged;
  final ValueChanged<double>? onChangeEnd;

  /// What is written at the end of the row. The value itself when null is not
  /// guessed: pass the text, formatted for the language.
  final String? valueLabel;
  final double min;
  final double max;
  final int? divisions;

  @override
  Widget build(BuildContext context) {
    final colors = DoxoraColorsTheme.of(context);
    final styles = DoxoraTextTheme.of(context);
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: DoxoraSizes.controlRow),
      child: LayoutBuilder(
        builder: (context, box) => Row(
          children: [
            ConstrainedBox(
              constraints: BoxConstraints(
                minWidth: DoxoraSizes.sliderLabelWidth,
                maxWidth: math.max(
                  DoxoraSizes.sliderLabelWidth,
                  box.maxWidth * _labelShare,
                ),
              ),
              child: ExcludeSemantics(
                child: Text(
                  label,
                  style: styles.label.copyWith(color: colors.textSecondary),
                ),
              ),
            ),
            Expanded(
              // Slider's own label is what a screen reader hears as the name;
              // the value indicator is switched off in the slider theme.
              child: Slider(
                value: value,
                min: min,
                max: max,
                divisions: divisions,
                label: label,
                semanticFormatterCallback: valueLabel == null
                    ? null
                    : (_) => valueLabel!,
                onChanged: onChanged,
                onChangeEnd: onChangeEnd,
              ),
            ),
            if (valueLabel != null)
              ConstrainedBox(
                constraints: const BoxConstraints(
                  minWidth: DoxoraSizes.sliderValueWidth,
                ),
                child: ExcludeSemantics(
                  child: Text(
                    valueLabel!,
                    textAlign: TextAlign.end,
                    style: styles.label.copyWith(
                      color: colors.textPrimary,
                      fontWeight: DoxoraFontWeights.semibold,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
