import 'package:document_app/core/brand/brand.dart';
import 'package:document_app/core/design/components/doxora_icon_button.dart';
import 'package:document_app/core/design/extensions/doxora_colors.dart';
import 'package:document_app/core/design/extensions/doxora_text.dart';
import 'package:document_app/core/design/icons/icons.g.dart';
import 'package:document_app/core/design/tokens.g.dart';
import 'package:document_app/features/home/presentation/home_metrics.dart';
import 'package:material_ui/material_ui.dart';

/// The top of Home: the brand mark and the name at the start, the settings
/// button at the end. It is a row of the page, not an app bar, so it scrolls
/// away with the rest.
class HomeAppBar extends StatelessWidget {
  const HomeAppBar({
    super.key,
    required this.settingsLabel,
    required this.onSettings,
  });

  /// What a screen reader says for the settings button (and its tooltip).
  final String settingsLabel;
  final VoidCallback onSettings;

  @override
  Widget build(BuildContext context) {
    final colors = DoxoraColorsTheme.of(context);
    final styles = DoxoraTextTheme.of(context);
    return SizedBox(
      height: DoxoraSizes.appBar,
      child: Padding(
        padding: const EdgeInsetsDirectional.only(
          start: DoxoraSpacing.s4,
          end: DoxoraSpacing.s2,
        ),
        child: Row(
          children: [
            const HomeBrandMark(),
            const SizedBox(width: DoxoraSpacing.s3),
            Expanded(
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: BrandName(
                  style: styles.title.copyWith(color: colors.textPrimary),
                ),
              ),
            ),
            DoxoraIconButton(
              icon: DoxoraIcons.gear,
              semanticLabel: settingsLabel,
              onPressed: onSettings,
            ),
          ],
        ),
      ),
    );
  }
}

/// The Doxora mark: the scan frame with its amber bar on a petrol tile, at the
/// small optical size of the logo spec (`brand.logo.optical.small` in the token
/// file). It never mirrors, and it is decoration: the name beside it is what a
/// screen reader reads.
class HomeBrandMark extends StatelessWidget {
  const HomeBrandMark({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = DoxoraColorsTheme.of(context);
    return ExcludeSemantics(
      child: CustomPaint(
        size: const Size.square(HomeMetrics.brandMark),
        painter: _BrandMarkPainter(
          tile: colors.brandHero,
          frame: colors.brandOnHero,
          bar: colors.accentMarker,
        ),
      ),
    );
  }
}

class _BrandMarkPainter extends CustomPainter {
  const _BrandMarkPainter({
    required this.tile,
    required this.frame,
    required this.bar,
  });

  final Color tile;
  final Color frame;
  final Color bar;

  // The logo grid, in the units of the token file.
  static const double _grid = 48;
  static const double _tileRadius = 14;
  static const double _stroke = 4.4;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / _grid);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(0, 0, _grid, _grid),
        const Radius.circular(_tileRadius),
      ),
      Paint()..color = tile,
    );
    const corner = Radius.circular(2);
    const round = Radius.circular(8);
    final path = Path()
      ..moveTo(12, 18)
      ..lineTo(12, 14)
      ..arcToPoint(const Offset(14, 12), radius: corner)
      ..lineTo(18, 12)
      ..moveTo(27, 12)
      ..lineTo(28, 12)
      ..arcToPoint(const Offset(36, 20), radius: round)
      ..moveTo(36, 28)
      ..arcToPoint(const Offset(28, 36), radius: round)
      ..lineTo(27, 36)
      ..moveTo(18, 36)
      ..lineTo(14, 36)
      ..arcToPoint(const Offset(12, 34), radius: corner)
      ..lineTo(12, 30);
    canvas.drawPath(
      path,
      Paint()
        ..color = frame
        ..style = PaintingStyle.stroke
        ..strokeWidth = _stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(17, 21.7, 14, 4.6),
        const Radius.circular(2.3),
      ),
      Paint()..color = bar,
    );
  }

  @override
  bool shouldRepaint(_BrandMarkPainter old) =>
      old.tile != tile || old.frame != frame || old.bar != bar;
}
