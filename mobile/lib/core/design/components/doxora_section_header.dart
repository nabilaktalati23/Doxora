import 'dart:math' as math;

import 'package:document_app/core/design/extensions/doxora_colors.dart';
import 'package:document_app/core/design/extensions/doxora_text.dart';
import 'package:document_app/core/design/tokens.g.dart';
import 'package:material_ui/material_ui.dart';

/// The heading of a section of a screen, with an optional link at the other
/// end ("See all").
///
/// The title is a heading for a screen reader. The link is a button whose touch
/// target is 48 dp tall, so the header is a few dp taller than the title alone;
/// the space above the title shrinks by what the target adds, so the title does
/// not move down. [actionLabel] comes from the caller.
class DoxoraSectionHeader extends StatelessWidget {
  const DoxoraSectionHeader({
    super.key,
    required this.title,
    this.actionLabel,
    this.onAction,
  }) : assert(
         (actionLabel == null) == (onAction == null),
         'A link needs both a label and an action.',
       );

  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final colors = DoxoraColorsTheme.of(context);
    final styles = DoxoraTextTheme.of(context);
    final hasAction = actionLabel != null;
    final lineHeight =
        (styles.headline.fontSize ?? 0) * (styles.headline.height ?? 1);
    // The 48 dp target is centred on the title: half of what it adds above the
    // title is taken off the space above.
    final added = hasAction
        ? math.max(0.0, (DoxoraSizes.touchTarget - lineHeight) / 2)
        : 0.0;
    return Padding(
      padding: EdgeInsetsDirectional.only(
        start: DoxoraSizes.gutterWide,
        end: DoxoraSizes.gutterWide,
        top: math.max(0.0, DoxoraSpacing.s6 - added),
        bottom: hasAction ? 0 : DoxoraSizes.sectionPaddingBottom,
      ),
      child: LayoutBuilder(
        builder: (context, box) => Row(
          children: [
            Expanded(
              child: Semantics(
                header: true,
                child: Text(
                  title,
                  style: styles.headline.copyWith(color: colors.textPrimary),
                ),
              ),
            ),
            if (hasAction)
              // A long link takes at most half the line and then wraps, so the
              // title keeps the rest and nothing overflows.
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: box.maxWidth / 2),
                child: Semantics(
                  button: true,
                  child: InkWell(
                    onTap: onAction,
                    borderRadius: BorderRadius.circular(DoxoraRadius.sm),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        minHeight: DoxoraSizes.touchTarget,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: DoxoraSpacing.s2,
                        ),
                        child: Center(
                          widthFactor: 1,
                          heightFactor: 1,
                          child: Text(
                            actionLabel!,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: styles.label.copyWith(
                              color: colors.brandPrimary,
                            ),
                          ),
                        ),
                      ),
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
