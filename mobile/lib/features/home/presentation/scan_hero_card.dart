import 'package:document_app/core/design/components/doxora_scan_frame.dart';
import 'package:document_app/core/design/extensions/doxora_colors.dart';
import 'package:document_app/core/design/extensions/doxora_text.dart';
import 'package:document_app/core/design/icons/doxora_icon.dart';
import 'package:document_app/core/design/icons/icons.g.dart';
import 'package:document_app/core/design/motion/doxora_press_feedback.dart';
import 'package:document_app/core/design/tokens.g.dart';
import 'package:document_app/features/home/presentation/home_metrics.dart';
import 'package:material_ui/material_ui.dart';

/// The one big action of Home: a petrol card with the four corners of the scan
/// frame, the words, and an amber button with the scan icon.
///
/// The whole card is the button, and it only does something when it is pressed:
/// opening the scanner (and the camera) belongs to the caller's [onPressed].
/// The text comes from the caller. A screen reader hears the title and the
/// line under it as one button.
class ScanHeroCard extends StatelessWidget {
  const ScanHeroCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.onPressed,
  });

  final String title;
  final String subtitle;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = DoxoraColorsTheme.of(context);
    final styles = DoxoraTextTheme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: DoxoraSizes.gutter),
      child: Semantics(
        button: true,
        label: '$title. $subtitle',
        excludeSemantics: true,
        onTap: onPressed,
        child: DoxoraPressFeedback(
          child: Material(
            color: colors.brandHero,
            borderRadius: BorderRadius.circular(DoxoraRadius.xl),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onPressed,
              overlayColor: WidgetStatePropertyAll(colors.brandOnHero),
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: HomeMetrics.heroMinHeight,
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    const Positioned.fill(child: DoxoraCornerBrackets()),
                    Padding(
                      padding: const EdgeInsetsDirectional.only(
                        start: DoxoraSpacing.s6,
                        end: DoxoraSpacing.s5,
                        top: DoxoraSpacing.s5,
                        bottom: DoxoraSpacing.s5,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  title,
                                  style: styles.title.copyWith(
                                    color: colors.brandOnHero,
                                  ),
                                ),
                                const SizedBox(height: DoxoraSpacing.s1),
                                Text(
                                  subtitle,
                                  style: styles.bodySmall.copyWith(
                                    color: colors.brandOnHero.withValues(
                                      alpha: 0.84,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: DoxoraSpacing.s3),
                          Container(
                            width: HomeMetrics.heroButton,
                            height: HomeMetrics.heroButton,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: colors.accentMarker,
                              borderRadius: BorderRadius.circular(
                                DoxoraRadius.lg,
                              ),
                            ),
                            child: DoxoraIcon(
                              DoxoraIcons.scan,
                              size: HomeMetrics.heroButtonIcon,
                              color: colors.accentOnMarker,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
