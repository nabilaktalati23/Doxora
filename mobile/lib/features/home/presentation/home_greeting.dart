import 'package:document_app/core/design/extensions/doxora_colors.dart';
import 'package:document_app/core/design/extensions/doxora_text.dart';
import 'package:document_app/core/design/icons/doxora_icon.dart';
import 'package:document_app/core/design/icons/icons.g.dart';
import 'package:document_app/core/design/tokens.g.dart';
import 'package:material_ui/material_ui.dart';

/// The greeting and, under it, the privacy line with its lock.
///
/// Both come from the caller in the language of the app; the greeting is a
/// heading for a screen reader.
class HomeGreeting extends StatelessWidget {
  const HomeGreeting({
    super.key,
    required this.greeting,
    required this.privacy,
  });

  final String greeting;
  final String privacy;

  @override
  Widget build(BuildContext context) {
    final colors = DoxoraColorsTheme.of(context);
    final styles = DoxoraTextTheme.of(context);
    return Padding(
      padding: const EdgeInsetsDirectional.only(
        start: DoxoraSizes.gutterWide,
        end: DoxoraSizes.gutterWide,
        top: DoxoraSpacing.s1,
        bottom: DoxoraSpacing.s4,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text(
              greeting,
              style: styles.display.copyWith(color: colors.textPrimary),
            ),
          ),
          const SizedBox(height: DoxoraSpacing.s1),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // A few dp down puts the lock on the middle of the first line.
              Padding(
                padding: const EdgeInsets.only(top: 2.5),
                child: DoxoraIcon(
                  DoxoraIcons.lock,
                  size: DoxoraSizes.iconSmall,
                  color: colors.textSecondary,
                ),
              ),
              const SizedBox(width: DoxoraSpacing.s2),
              Expanded(
                child: Text(
                  privacy,
                  style: styles.bodySmall.copyWith(color: colors.textSecondary),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
