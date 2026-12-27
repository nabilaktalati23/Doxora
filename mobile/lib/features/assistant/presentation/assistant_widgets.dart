import 'dart:math' as math;

import 'package:document_app/core/design/extensions/doxora_motion.dart';
import 'package:document_app/core/design/extensions/doxora_text.dart';
import 'package:document_app/core/design/icons/doxora_icon.dart';
import 'package:document_app/core/design/icons/doxora_icon_data.dart';
import 'package:document_app/core/design/icons/icons.g.dart';
import 'package:document_app/core/design/motion/doxora_ambient.dart';
import 'package:document_app/core/design/motion/doxora_appear.dart';
import 'package:document_app/core/design/motion/doxora_press_feedback.dart';
import 'package:document_app/core/design/tokens.g.dart';
import 'package:document_app/features/assistant/domain/assistant_models.dart';
import 'package:document_app/features/assistant/presentation/assistant_icons.dart';
import 'package:document_app/features/assistant/presentation/assistant_style.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

/// A rounded tile with an icon in it.
class AssistantIconTile extends StatelessWidget {
  const AssistantIconTile({
    super.key,
    required this.icon,
    this.size = 44,
    this.iconSize,
    this.background,
    this.foreground,
    this.gradient,
    this.radius,
  });

  final DoxoraIconData icon;
  final double size;
  final double? iconSize;
  final Color? background;
  final Color? foreground;

  /// When given, it fills the tile instead of [background].
  final Gradient? gradient;
  final double? radius;

  @override
  Widget build(BuildContext context) {
    final style = AssistantStyle.of(context);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: gradient == null ? background ?? style.petrolSoft : null,
        gradient: gradient,
        borderRadius: BorderRadius.circular(radius ?? size * 0.34),
      ),
      alignment: Alignment.center,
      child: ExcludeSemantics(
        child: DoxoraIcon(
          icon,
          size: iconSize ?? size * 0.5,
          color: foreground ?? style.petrolInk,
        ),
      ),
    );
  }
}

/// The main action of a screen: a Petrol gradient, a soft lift, a press that
/// gives way under the finger and (for "try again") an icon that turns once.
class AssistantPrimaryButton extends StatefulWidget {
  const AssistantPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.expand = true,
    this.turnIcon = false,
    this.compact = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final DoxoraIconData? icon;
  final bool expand;

  /// A lower button, for a place inside a card.
  final bool compact;

  /// Whether the icon makes one turn when the button is pressed.
  final bool turnIcon;

  @override
  State<AssistantPrimaryButton> createState() => _AssistantPrimaryButtonState();
}

class _AssistantPrimaryButtonState extends State<AssistantPrimaryButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _turn = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 560),
  );

  @override
  void dispose() {
    _turn.dispose();
    super.dispose();
  }

  void _pressed() {
    if (widget.turnIcon && !DoxoraMotionTheme.of(context).reduced) {
      _turn.forward(from: 0);
    }
    widget.onPressed?.call();
  }

  @override
  Widget build(BuildContext context) {
    final style = AssistantStyle.of(context);
    final styles = DoxoraTextTheme.of(context);
    final enabled = widget.onPressed != null;
    final radius = BorderRadius.circular(DoxoraRadius.md + 2);
    final foreground = enabled ? Colors.white : style.textTertiary;
    final icon = widget.icon;
    return DoxoraPressFeedback(
      enabled: enabled,
      child: Semantics(
        button: true,
        enabled: enabled,
        label: widget.label,
        excludeSemantics: true,
        onTap: enabled ? _pressed : null,
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: enabled ? style.primaryGradient : null,
            color: enabled ? null : style.surfaceStrong,
            borderRadius: radius,
            boxShadow: enabled ? style.liftShadow : null,
          ),
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              onTap: enabled ? _pressed : null,
              borderRadius: radius,
              splashColor: Colors.white.withValues(alpha: 0.16),
              highlightColor: Colors.white.withValues(alpha: 0.08),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: widget.compact
                      ? DoxoraSizes.button - 4
                      : DoxoraSizes.buttonLarge,
                  minWidth: widget.expand ? double.infinity : 0,
                ),
                child: Padding(
                  padding: EdgeInsetsDirectional.symmetric(
                    horizontal: widget.compact
                        ? DoxoraSpacing.s4
                        : DoxoraSpacing.s5,
                    vertical: DoxoraSpacing.s2,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (icon != null) ...[
                        RotationTransition(
                          turns: CurvedAnimation(
                            parent: _turn,
                            curve: Curves.easeInOutCubic,
                          ),
                          child: DoxoraIcon(
                            icon,
                            size: DoxoraSizes.iconSmall,
                            color: foreground,
                          ),
                        ),
                        const SizedBox(width: DoxoraSpacing.s2),
                      ],
                      Flexible(
                        child: Text(
                          widget.label,
                          overflow: TextOverflow.ellipsis,
                          style: styles.labelLarge.copyWith(color: foreground),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A message in a tone: an icon, a line, perhaps a second line and an action.
/// It is read out when it appears.
class AssistantNotice extends StatelessWidget {
  const AssistantNotice({
    super.key,
    required this.tone,
    required this.icon,
    required this.title,
    this.message,
    this.actionLabel,
    this.onAction,
  }) : assert(
         (actionLabel == null) == (onAction == null),
         'An action needs both a label and a callback.',
       );

  final AssistantTone tone;
  final DoxoraIconData icon;
  final String title;
  final String? message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final style = AssistantStyle.of(context);
    final styles = DoxoraTextTheme.of(context);
    final colors = style.tone(tone);
    return DoxoraAppear(
      rise: 8,
      scaleFrom: 0.99,
      duration: const Duration(milliseconds: 320),
      child: Semantics(
        container: true,
        liveRegion: true,
        child: Container(
          padding: const EdgeInsetsDirectional.fromSTEB(
            DoxoraSpacing.s3,
            DoxoraSpacing.s3,
            DoxoraSpacing.s3,
            DoxoraSpacing.s3,
          ),
          decoration: BoxDecoration(
            color: colors.background,
            borderRadius: BorderRadius.circular(DoxoraRadius.md),
            border: Border.all(color: colors.accent.withValues(alpha: 0.22)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AssistantIconTile(
                icon: icon,
                size: 34,
                iconSize: 19,
                radius: 11,
                background: colors.accent.withValues(alpha: 0.16),
                foreground: colors.accent,
              ),
              const SizedBox(width: DoxoraSpacing.s3),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: styles.labelLarge.copyWith(color: colors.ink),
                      ),
                      if (message != null)
                        Text(
                          message!,
                          style: styles.bodySmall.copyWith(color: colors.ink),
                        ),
                      if (actionLabel != null)
                        Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: TextButton(
                            onPressed: onAction,
                            style: TextButton.styleFrom(
                              foregroundColor: colors.ink,
                              padding: EdgeInsets.zero,
                              minimumSize: const Size(0, 36),
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            child: Text(
                              actionLabel!,
                              style: styles.labelLarge.copyWith(
                                color: colors.ink,
                                decoration: TextDecoration.underline,
                                decorationColor: colors.ink,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A short status in a pill: a dot in the colour of the tone and a line. The dot
/// breathes when [alive] is set (something is happening).
class AssistantStatusPill extends StatelessWidget {
  const AssistantStatusPill({
    super.key,
    required this.tone,
    required this.label,
    this.alive = false,
    this.maxLines = 2,
    this.bare = false,
  });

  final AssistantTone tone;
  final String label;
  final bool alive;
  final int maxLines;

  /// Without the tinted pill around it: just the dot and the line, for a small
  /// place such as a header.
  final bool bare;

  @override
  Widget build(BuildContext context) {
    final style = AssistantStyle.of(context);
    final styles = DoxoraTextTheme.of(context);
    final colors = style.tone(tone);
    return AnimatedContainer(
      duration: DoxoraMotionTheme.of(context).base,
      curve: DoxoraEasing.standard,
      padding: bare
          ? EdgeInsets.zero
          : const EdgeInsetsDirectional.symmetric(
              horizontal: DoxoraSpacing.s3,
              vertical: 6,
            ),
      decoration: BoxDecoration(
        color: bare ? Colors.transparent : colors.background,
        borderRadius: BorderRadius.circular(DoxoraRadius.full),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _dot(colors.accent),
          const SizedBox(width: DoxoraSpacing.s2),
          Flexible(
            child: Text(
              label,
              maxLines: maxLines,
              overflow: TextOverflow.ellipsis,
              style: styles.caption.copyWith(
                color: bare ? style.textSecondary : colors.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _dot(Color colour) {
    Widget dot(double scale, double halo) => SizedBox.square(
      dimension: 14,
      child: Center(
        child: Container(
          width: 8 * scale,
          height: 8 * scale,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: colour,
            boxShadow: [
              BoxShadow(
                color: colour.withValues(alpha: 0.4 * halo),
                blurRadius: 6 * halo,
                spreadRadius: 2 * halo,
              ),
            ],
          ),
        ),
      ),
    );
    if (!alive) return dot(1, 0);
    return DoxoraLoop(
      period: const Duration(milliseconds: 1500),
      builder: (context, t, _) {
        final s = 0.5 + 0.5 * math.sin(2 * math.pi * t);
        return dot(0.9 + 0.2 * s, s);
      },
    );
  }
}

/// The document the assistant is about: a small page with its type, its name and
/// a line under it.
class AssistantDocumentCard extends StatelessWidget {
  const AssistantDocumentCard({
    super.key,
    required this.title,
    this.badge,
    this.subtitle,
    this.trailing,
  });

  final String title;

  /// The type shown on the little page (`PDF`), if it is worth showing.
  final String? badge;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final style = AssistantStyle.of(context);
    final styles = DoxoraTextTheme.of(context);
    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(
        DoxoraSpacing.s3,
        DoxoraSpacing.s3,
        DoxoraSpacing.s4,
        DoxoraSpacing.s3,
      ),
      decoration: style.card(radius: DoxoraRadius.lg),
      child: Row(
        children: [
          _Page(badge: badge),
          const SizedBox(width: DoxoraSpacing.s3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: styles.labelLarge.copyWith(color: style.ink),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: styles.caption.copyWith(color: style.textSecondary),
                  ),
                ],
              ],
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: DoxoraSpacing.s3),
            trailing!,
          ],
        ],
      ),
    );
  }
}

/// A small page with a folded corner and the type of the file in a badge.
class _Page extends StatelessWidget {
  const _Page({this.badge});

  final String? badge;

  @override
  Widget build(BuildContext context) {
    final style = AssistantStyle.of(context);
    final styles = DoxoraTextTheme.of(context);
    return SizedBox(
      width: 46,
      height: 56,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          Container(
            width: 44,
            height: 54,
            decoration: BoxDecoration(
              color: style.petrolSoft,
              borderRadius: BorderRadius.circular(DoxoraRadius.sm - 2),
            ),
            alignment: Alignment.topCenter,
            padding: const EdgeInsets.only(top: 9),
            child: ExcludeSemantics(
              child: DoxoraIcon(
                DoxoraIcons.file,
                size: 24,
                color: style.petrolInk,
              ),
            ),
          ),
          if (badge != null)
            PositionedDirectional(
              bottom: -2,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                decoration: BoxDecoration(
                  gradient: style.primaryGradient,
                  borderRadius: BorderRadius.circular(DoxoraRadius.full),
                  border: Border.all(color: style.surface, width: 1.5),
                ),
                child: Text(
                  badge!,
                  style: styles.caption.copyWith(
                    color: Colors.white,
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                    height: 1.5,
                    letterSpacing: 0.3,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// The stages of the work as a line of steps: the ones done are ticked, the one
/// in progress pulses in Amber, the ones to come wait. With [allDone] every step
/// is ticked.
class AssistantStepper extends StatelessWidget {
  const AssistantStepper({
    super.key,
    required this.labels,
    required this.current,
    this.allDone = false,
  });

  final List<String> labels;

  /// The index of the step being done.
  final int current;
  final bool allDone;

  static const double _node = 30;
  static const double _nodeWidth = 76;

  @override
  Widget build(BuildContext context) {
    final style = AssistantStyle.of(context);
    final motion = DoxoraMotionTheme.of(context);
    final last = labels.length - 1;
    return Semantics(
      container: true,
      label: labels[current.clamp(0, last)],
      value: '${(allDone ? labels.length : current + 1)}/${labels.length}',
      excludeSemantics: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i <= last; i++) ...[
            _step(context, i),
            if (i < last)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: (_node - 3.5) / 2),
                  child: _line(style, motion, allDone || i < current),
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _line(AssistantStyle style, DoxoraMotion motion, bool filled) {
    return Container(
      height: 3.5,
      decoration: BoxDecoration(
        color: style.surfaceStrong,
        borderRadius: BorderRadius.circular(DoxoraRadius.full),
      ),
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(end: filled ? 1 : 0),
        duration: motion.slow,
        curve: motion.standard,
        builder: (context, v, _) => Align(
          alignment: AlignmentDirectional.centerStart,
          child: FractionallySizedBox(
            widthFactor: v,
            heightFactor: 1,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: style.primaryGradient,
                borderRadius: BorderRadius.circular(DoxoraRadius.full),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _step(BuildContext context, int i) {
    final style = AssistantStyle.of(context);
    final styles = DoxoraTextTheme.of(context);
    final motion = DoxoraMotionTheme.of(context);
    final done = allDone || i < current;
    final active = !done && i == current;
    return SizedBox(
      width: _nodeWidth,
      child: Column(
        children: [
          AnimatedContainer(
            duration: motion.base,
            curve: motion.standard,
            width: _node,
            height: _node,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: done ? style.primaryGradient : null,
              color: done
                  ? null
                  : active
                  ? style.surface
                  : style.surfaceStrong,
              border: Border.all(
                color: done
                    ? Colors.transparent
                    : active
                    ? style.petrol
                    : style.border,
                width: active ? 2.2 : 1,
              ),
              boxShadow: done ? style.liftShadow : null,
            ),
            alignment: Alignment.center,
            child: AnimatedSwitcher(
              duration: motion.base,
              switchInCurve: motion.settle,
              transitionBuilder: (child, animation) =>
                  ScaleTransition(scale: animation, child: child),
              child: done
                  ? DoxoraIcon(
                      DoxoraIcons.check,
                      key: const ValueKey('done'),
                      size: 17,
                      color: Colors.white,
                    )
                  : active
                  ? _pulse(style)
                  : Container(
                      key: const ValueKey('todo'),
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: style.textTertiary.withValues(alpha: 0.5),
                      ),
                    ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            labels[i],
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: styles.caption.copyWith(
              color: done || active ? style.ink : style.textTertiary,
              fontWeight: active ? FontWeight.w600 : FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  /// The Amber light of the step being done: it swells and shrinks.
  Widget _pulse(AssistantStyle style) => DoxoraLoop(
    key: const ValueKey('active'),
    period: const Duration(milliseconds: 1400),
    builder: (context, t, _) {
      final s = 0.5 + 0.5 * math.sin(2 * math.pi * t);
      return Container(
        width: 11 + 3 * s,
        height: 11 + 3 * s,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: style.amber,
          boxShadow: [
            BoxShadow(
              color: style.amber.withValues(alpha: 0.5 * s),
              blurRadius: 8,
              spreadRadius: 1,
            ),
          ],
        ),
      );
    },
  );
}

/// A bar for the work in progress. With a [value] it fills smoothly; without one
/// (the length of the work is not known) a light runs along it. A soft shine
/// crosses the fill so that it is clearly alive.
class AssistantProgressBar extends StatelessWidget {
  const AssistantProgressBar({
    super.key,
    required this.label,
    this.value,
    this.cancelLabel,
    this.onCancel,
  }) : assert(
         (cancelLabel == null) == (onCancel == null),
         'Cancel needs both a label and an action.',
       );

  final String label;

  /// 0 to 1, or null when it is not known.
  final double? value;
  final String? cancelLabel;
  final VoidCallback? onCancel;

  @override
  Widget build(BuildContext context) {
    final style = AssistantStyle.of(context);
    final styles = DoxoraTextTheme.of(context);
    final motion = DoxoraMotionTheme.of(context);
    final share = value == null || value!.isNaN ? null : value!.clamp(0.0, 1.0);
    final percent = share == null
        ? null
        : NumberFormat.percentPattern(
            Localizations.localeOf(context).toString(),
          ).format(share);
    return Semantics(
      container: true,
      label: label,
      value: percent,
      excludeSemantics: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: styles.body.copyWith(color: style.ink),
                ),
              ),
              if (percent != null) ...[
                const SizedBox(width: DoxoraSpacing.s2),
                Text(
                  percent,
                  style: styles.labelLarge.copyWith(color: style.petrolInk),
                ),
              ],
              if (onCancel != null)
                Padding(
                  padding: const EdgeInsetsDirectional.only(
                    start: DoxoraSpacing.s2,
                  ),
                  child: TextButton(
                    onPressed: onCancel,
                    style: TextButton.styleFrom(
                      foregroundColor: style.petrolInk,
                      minimumSize: const Size(0, 36),
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                    ),
                    child: Text(
                      cancelLabel!,
                      style: styles.labelLarge.copyWith(color: style.petrolInk),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: DoxoraSpacing.s2),
          ClipRRect(
            borderRadius: BorderRadius.circular(DoxoraRadius.full),
            child: Container(
              height: 10,
              color: style.surfaceStrong,
              child: share == null
                  ? _runner(style)
                  : TweenAnimationBuilder<double>(
                      tween: Tween<double>(end: share),
                      duration: motion.moderate,
                      curve: motion.standard,
                      builder: (context, shown, _) => Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: FractionallySizedBox(
                          widthFactor: shown,
                          heightFactor: 1,
                          child: _fill(style, shine: true),
                        ),
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _fill(AssistantStyle style, {required bool shine}) => Stack(
    fit: StackFit.expand,
    children: [
      DecoratedBox(decoration: BoxDecoration(gradient: style.primaryGradient)),
      if (shine)
        DoxoraLoop(
          period: const Duration(milliseconds: 1800),
          rest: 0.5,
          builder: (context, t, _) => DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: AlignmentDirectional(-1.6 + 3.2 * t, 0),
                end: AlignmentDirectional(-0.6 + 3.2 * t, 0),
                colors: [
                  Colors.white.withValues(alpha: 0),
                  Colors.white.withValues(alpha: 0.38),
                  Colors.white.withValues(alpha: 0),
                ],
              ),
            ),
          ),
        ),
    ],
  );

  /// The light that runs along a bar of unknown length.
  Widget _runner(AssistantStyle style) => DoxoraLoop(
    period: const Duration(milliseconds: 1500),
    rest: 0.4,
    builder: (context, t, _) {
      const width = 0.38;
      // From just off the start to just off the end.
      final x = -1 + 2 * ((t * (1 + width)) - width / 2) / (1 - width);
      return Align(
        alignment: AlignmentDirectional(x.clamp(-1.0, 1.0), 0),
        child: FractionallySizedBox(
          widthFactor: width,
          heightFactor: 1,
          child: _fill(style, shine: false),
        ),
      );
    },
  );
}

/// The first screen's card: a page rising and falling gently inside a dashed
/// outline that creeps along its edge. It carries the action under it. A press
/// anywhere on it calls [onTap].
class AssistantUploadCard extends StatelessWidget {
  const AssistantUploadCard({
    super.key,
    required this.hint,
    required this.onTap,
    required this.child,
  });

  final String hint;
  final VoidCallback onTap;

  /// The button.
  final Widget child;

  static const double _radius = 28;

  @override
  Widget build(BuildContext context) {
    final style = AssistantStyle.of(context);
    final styles = DoxoraTextTheme.of(context);
    return DoxoraPressFeedback(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: DoxoraLoop(
          period: const Duration(seconds: 14),
          rest: 0.0,
          builder: (context, t, content) => CustomPaint(
            foregroundPainter: _DashedBorderPainter(
              colour: style.petrol.withValues(alpha: style.dark ? 0.7 : 0.42),
              phase: t,
              radius: _radius,
            ),
            child: content,
          ),
          child: Container(
            padding: const EdgeInsetsDirectional.fromSTEB(
              DoxoraSpacing.s5,
              DoxoraSpacing.s4,
              DoxoraSpacing.s5,
              DoxoraSpacing.s4,
            ),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(_radius),
              color: style.surface,
              boxShadow: style.cardShadow,
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  style.surface,
                  Color.lerp(style.surface, style.petrolSoft, 0.7)!,
                ],
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Center(child: _FloatingPage()),
                const SizedBox(height: DoxoraSpacing.s3),
                Text(
                  hint,
                  textAlign: TextAlign.center,
                  style: styles.bodySmall.copyWith(color: style.textSecondary),
                ),
                const SizedBox(height: DoxoraSpacing.s3),
                child,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The tile of the upload card: it floats, a ring breathes behind it and a spark
/// twinkles on its corner.
class _FloatingPage extends StatelessWidget {
  const _FloatingPage();

  @override
  Widget build(BuildContext context) {
    final style = AssistantStyle.of(context);
    return ExcludeSemantics(
      child: SizedBox(
        width: 92,
        height: 80,
        child: DoxoraLoop(
          period: const Duration(milliseconds: 3600),
          rest: 0.25,
          builder: (context, t, _) {
            final wave = math.sin(2 * math.pi * t);
            final ring = (t * 1.0) % 1.0;
            return Stack(
              alignment: Alignment.center,
              clipBehavior: Clip.none,
              children: [
                // The ring that breathes out and fades.
                Opacity(
                  opacity: (1 - ring) * 0.5,
                  child: Container(
                    width: 64 + 24 * ring,
                    height: 64 + 24 * ring,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: style.petrol.withValues(alpha: 0.5),
                      ),
                    ),
                  ),
                ),
                Transform.translate(
                  offset: Offset(0, -5 * wave),
                  child: AssistantIconTile(
                    icon: AssistantIcons.uploadDoc,
                    size: 62,
                    iconSize: 31,
                    radius: 22,
                    gradient: style.primaryGradient,
                    foreground: Colors.white,
                  ),
                ),
                PositionedDirectional(
                  end: 6,
                  top: 4 - 5 * wave,
                  child: Transform.scale(
                    scale: 0.75 + 0.3 * (0.5 + 0.5 * math.sin(4 * math.pi * t)),
                    child: DoxoraIcon(
                      AssistantIcons.sparkles,
                      size: 24,
                      color: style.amber,
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  const _DashedBorderPainter({
    required this.colour,
    required this.phase,
    required this.radius,
  });

  final Color colour;

  /// 0 to 1: how far the dashes have crept.
  final double phase;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    const dash = 7.0;
    const gap = 6.0;
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(0.75, 0.75, size.width - 1.5, size.height - 1.5),
          Radius.circular(radius),
        ),
      );
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round
      ..color = colour;
    for (final metric in path.computeMetrics()) {
      // One whole pattern per turn of the loop, so it repeats without a jump.
      var at = -phase * (dash + gap) * 12 % (dash + gap) - (dash + gap);
      while (at < metric.length) {
        final from = math.max(0.0, at);
        final to = math.min(metric.length, at + dash);
        if (to > from) canvas.drawPath(metric.extractPath(from, to), paint);
        at += dash + gap;
      }
    }
  }

  @override
  bool shouldRepaint(_DashedBorderPainter old) =>
      old.phase != phase || old.colour != colour || old.radius != radius;
}

/// What kind of trouble it is. Each kind has its own colour, icon and wording,
/// so that a lost connection never looks like a broken server.
enum AssistantProblemKind {
  /// The way to the service is down: it may come back.
  network,

  /// The service answered, but could not do the work.
  service,

  /// The service wants an access code that is missing or wrong.
  access,

  /// The document cannot be used.
  document,
}

/// The kind of trouble a problem is.
AssistantProblemKind assistantProblemKind(AssistantProblem problem) =>
    switch (problem) {
      AssistantProblem.noConnection ||
      AssistantProblem.timeout ||
      AssistantProblem.badAddress => AssistantProblemKind.network,
      AssistantProblem.unauthorized => AssistantProblemKind.access,
      AssistantProblem.notConfigured ||
      AssistantProblem.busy ||
      AssistantProblem.emptyAnswer ||
      AssistantProblem.server => AssistantProblemKind.service,
      AssistantProblem.passwordProtected ||
      AssistantProblem.unreadable ||
      AssistantProblem.noText ||
      AssistantProblem.readingFailed ||
      AssistantProblem.tooLarge ||
      AssistantProblem.blocked => AssistantProblemKind.document,
    };

extension AssistantProblemKindLook on AssistantProblemKind {
  AssistantTone get tone => switch (this) {
    AssistantProblemKind.network => AssistantTone.warning,
    AssistantProblemKind.service => AssistantTone.error,
    AssistantProblemKind.access => AssistantTone.info,
    AssistantProblemKind.document => AssistantTone.warning,
  };

  DoxoraIconData get icon => switch (this) {
    AssistantProblemKind.network => AssistantIcons.cloudOff,
    AssistantProblemKind.service => AssistantIcons.server,
    AssistantProblemKind.access => DoxoraIcons.lock,
    AssistantProblemKind.document => DoxoraIcons.file,
  };
}

/// What went wrong, in a card of its own colour: a large tile with the icon of
/// the kind of trouble, a heading, the sentence, a line saying which server was
/// tried, and the actions.
class AssistantProblemCard extends StatelessWidget {
  const AssistantProblemCard({
    super.key,
    required this.kind,
    required this.heading,
    required this.message,
    this.detail,
    this.actions = const [],
  });

  final AssistantProblemKind kind;
  final String heading;
  final String message;

  /// A small line under the message (the server that was tried).
  final String? detail;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final style = AssistantStyle.of(context);
    final styles = DoxoraTextTheme.of(context);
    final tone = style.tone(kind.tone);
    return Semantics(
      container: true,
      liveRegion: true,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(DoxoraRadius.xl - 4),
        child: DecoratedBox(
          decoration: style.card(radius: DoxoraRadius.xl - 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // A band of the tone along the top.
              Container(
                height: 5,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [tone.accent, tone.accent.withValues(alpha: 0.45)],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(DoxoraSpacing.s5),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(child: _ProblemTile(kind: kind)),
                    const SizedBox(height: DoxoraSpacing.s4),
                    Text(
                      heading,
                      textAlign: TextAlign.center,
                      style: styles.headline.copyWith(color: style.ink),
                    ),
                    const SizedBox(height: DoxoraSpacing.s2),
                    Text(
                      message,
                      textAlign: TextAlign.center,
                      style: styles.body.copyWith(color: style.textSecondary),
                    ),
                    if (detail != null) ...[
                      const SizedBox(height: DoxoraSpacing.s3),
                      Center(
                        child: Container(
                          padding: const EdgeInsetsDirectional.symmetric(
                            horizontal: DoxoraSpacing.s3,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: style.surfaceStrong.withValues(alpha: 0.7),
                            borderRadius: BorderRadius.circular(
                              DoxoraRadius.full,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              DoxoraIcon(
                                DoxoraIcons.globe,
                                size: 15,
                                color: style.textSecondary,
                              ),
                              const SizedBox(width: DoxoraSpacing.s2),
                              Flexible(
                                child: Text(
                                  detail!,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: styles.caption.copyWith(
                                    color: style.textSecondary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                    if (actions.isNotEmpty) ...[
                      const SizedBox(height: DoxoraSpacing.s5),
                      ...actions,
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The big tile of a problem card. It arrives with a small shake, once.
class _ProblemTile extends StatelessWidget {
  const _ProblemTile({required this.kind});

  final AssistantProblemKind kind;

  @override
  Widget build(BuildContext context) {
    final style = AssistantStyle.of(context);
    final motion = DoxoraMotionTheme.of(context);
    final tone = style.tone(kind.tone);
    final tile = AssistantIconTile(
      icon: kind.icon,
      size: 72,
      iconSize: 36,
      radius: 26,
      background: tone.accent.withValues(alpha: style.dark ? 0.2 : 0.14),
      foreground: tone.accent,
    );
    if (motion.reduced) return tile;
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: const Duration(milliseconds: 700),
      curve: Curves.linear,
      child: tile,
      builder: (context, t, child) {
        final shake =
            math.sin(t * math.pi * 2 * motion.shakeCycles) *
            (1 - t) *
            motion.shakeAmplitude *
            0.8;
        return Transform.translate(offset: Offset(shake, 0), child: child);
      },
    );
  }
}
