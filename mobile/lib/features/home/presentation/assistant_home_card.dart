import 'package:document_app/core/design/extensions/doxora_text.dart';
import 'package:document_app/core/design/icons/doxora_icon.dart';
import 'package:document_app/core/design/icons/icons.g.dart';
import 'package:document_app/core/design/motion/doxora_press_feedback.dart';
import 'package:document_app/core/design/typography.dart' show DoxoraTextStyles;
import 'package:document_app/core/design/tokens.g.dart';
import 'package:document_app/features/assistant/presentation/assistant_icons.dart';
import 'package:document_app/features/assistant/presentation/assistant_robot.dart';
import 'package:document_app/features/assistant/presentation/assistant_style.dart';
import 'package:material_ui/material_ui.dart';

/// The way into the document assistant, on Home: its robot, a line about what it
/// does and an arrow. The whole card is the button; the robot is drawn by the card
/// (pressing it does the same).
class AssistantHomeCard extends StatelessWidget {
  const AssistantHomeCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.onPressed,
  });

  final String title;
  final String subtitle;
  final VoidCallback onPressed;

  static const double _robot = 92;

  @override
  Widget build(BuildContext context) {
    final style = AssistantStyle.of(context);
    final styles = DoxoraTextTheme.of(context);
    final shape = BorderRadius.circular(DoxoraRadius.xl);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: DoxoraSizes.gutter),
      child: Semantics(
        button: true,
        label: '$title. $subtitle',
        excludeSemantics: true,
        onTap: onPressed,
        child: DoxoraPressFeedback(
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: shape,
              boxShadow: style.cardShadow,
            ),
            child: Material(
              // A white card with a cool Petrol tint towards its far side.
              color: style.surface,
              shape: RoundedRectangleBorder(
                borderRadius: shape,
                side: BorderSide(color: style.border),
              ),
              clipBehavior: Clip.antiAlias,
              child: Ink(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: AlignmentDirectional.centerStart,
                    end: AlignmentDirectional.centerEnd,
                    colors: [
                      style.surface,
                      Color.lerp(style.surface, style.petrolSoft, 0.85)!,
                    ],
                  ),
                ),
                child: InkWell(
                  onTap: onPressed,
                  child: Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(
                      DoxoraSpacing.s3,
                      DoxoraSpacing.s3,
                      DoxoraSpacing.s4,
                      DoxoraSpacing.s3,
                    ),
                    child: Row(
                      children: [
                        ExcludeSemantics(
                          child: Hero(
                            tag: assistantRobotHeroTag,
                            child: AssistantRobot(
                              mood: RobotMood.idle,
                              size: _robot,
                              onTap: onPressed,
                            ),
                          ),
                        ),
                        const SizedBox(width: DoxoraSpacing.s4),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _aiTag(style, styles),
                              const SizedBox(height: DoxoraSpacing.s2),
                              Text(
                                title,
                                style: styles.headline.copyWith(
                                  color: style.ink,
                                ),
                              ),
                              const SizedBox(height: DoxoraSpacing.s1),
                              Text(
                                subtitle,
                                style: styles.bodySmall.copyWith(
                                  color: style.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: DoxoraSpacing.s2),
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: style.primaryGradient,
                            boxShadow: style.liftShadow,
                          ),
                          alignment: Alignment.center,
                          child: const _Arrow(),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// A small "AI" tag with a spark: the one place Amber marks the card.
  Widget _aiTag(AssistantStyle style, DoxoraTextStyles styles) => Container(
    padding: const EdgeInsetsDirectional.fromSTEB(6, 3, 9, 3),
    decoration: BoxDecoration(
      color: style.petrolSoft,
      borderRadius: BorderRadius.circular(DoxoraRadius.full),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        DoxoraIcon(AssistantIcons.sparkles, size: 14, color: style.amber),
        const SizedBox(width: 4),
        Text(
          'AI',
          style: styles.caption.copyWith(
            color: style.petrolInk,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.4,
          ),
        ),
      ],
    ),
  );
}

class _Arrow extends StatelessWidget {
  const _Arrow();

  @override
  Widget build(BuildContext context) => DoxoraIcon(
    DoxoraIcons.chev,
    size: 22,
    color: Colors.white,
    mirrorInRtl: true,
  );
}
