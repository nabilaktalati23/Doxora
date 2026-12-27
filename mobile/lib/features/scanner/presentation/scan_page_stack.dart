import 'dart:io';

import 'package:document_app/core/design/extensions/doxora_colors.dart';
import 'package:document_app/core/design/extensions/doxora_motion.dart';
import 'package:document_app/core/design/extensions/doxora_text.dart';
import 'package:document_app/core/design/tokens.g.dart';
import 'package:material_ui/material_ui.dart';

/// The pages of the scan so far, as a small stack beside the shutter: the last
/// page taken on top, two sheets showing behind it when there are more, and a
/// badge with the count. Every page in it is already saved.
///
/// The picture is read from the saved original at the size it is shown, so a
/// 12-megapixel capture is never decoded whole to draw a 56 dp thumbnail.
class ScanPageStack extends StatefulWidget {
  const ScanPageStack({
    super.key,
    required this.count,
    required this.top,
    required this.label,
  });

  /// Pages in the document.
  final int count;

  /// The file of the page on top (the last one taken); null shows a plain sheet.
  final File? top;

  /// What a screen reader says: the count of pages taken.
  final String label;

  static const double width = 56;
  static const double height = 72;
  static const double _lift = 5;

  @override
  State<ScanPageStack> createState() => _ScanPageStackState();
}

class _ScanPageStackState extends State<ScanPageStack>
    with SingleTickerProviderStateMixin {
  // A page was added: the stack pops (it also pops when it first appears).
  late final AnimationController _pop = AnimationController(vsync: this);
  bool _started = false;

  int get count => widget.count;
  File? get top => widget.top;
  String get label => widget.label;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final motion = DoxoraMotionTheme.of(context);
    _pop.duration = motion.slow;
    if (!_started) {
      _started = true;
      if (motion.reduced) {
        _pop.value = 1;
      } else {
        _pop.forward(from: 0);
      }
    }
  }

  @override
  void didUpdateWidget(ScanPageStack old) {
    super.didUpdateWidget(old);
    if (widget.count > old.count && !DoxoraMotionTheme.of(context).reduced) {
      _pop.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _pop.dispose();
    super.dispose();
  }

  static const double width = ScanPageStack.width;
  static const double height = ScanPageStack.height;
  static const double _lift = ScanPageStack._lift;

  @override
  Widget build(BuildContext context) {
    final colors = DoxoraColorsTheme.of(context);
    final styles = DoxoraTextTheme.of(context);
    final motion = DoxoraMotionTheme.of(context);
    final behind = count > 2 ? 2 : count - 1;
    final radius = BorderRadius.circular(DoxoraRadius.sm);
    return Semantics(
      liveRegion: true,
      label: label,
      excludeSemantics: true,
      child: ScaleTransition(
        scale: Tween<double>(
          begin: 0.78,
          end: 1,
        ).animate(CurvedAnimation(parent: _pop, curve: motion.lock)),
        child: SizedBox(
          width: width + _lift * 2,
          height: height + _lift * 2,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              for (var i = behind; i >= 1; i--)
                PositionedDirectional(
                  start: _lift + i * _lift,
                  top: _lift - i * (_lift - 1),
                  width: width,
                  height: height,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: colors.scannerOnChrome.withValues(
                        alpha: i == 1 ? 0.55 : 0.3,
                      ),
                      borderRadius: radius,
                    ),
                  ),
                ),
              PositionedDirectional(
                start: _lift,
                top: _lift,
                width: width,
                height: height,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: radius,
                    border: Border.all(color: colors.scannerOnChrome, width: 2),
                    color: colors.scannerScrim,
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(DoxoraRadius.sm - 2),
                    child: top == null
                        ? const SizedBox.expand()
                        : Image.file(
                            top!,
                            fit: BoxFit.cover,
                            cacheWidth: 168,
                            gaplessPlayback: true,
                            errorBuilder: (_, _, _) => const SizedBox.expand(),
                          ),
                  ),
                ),
              ),
              PositionedDirectional(
                end: 0,
                top: 0,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: colors.scannerFrame,
                    borderRadius: BorderRadius.circular(DoxoraRadius.full),
                  ),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      minWidth: 24,
                      minHeight: 24,
                    ),
                    child: Center(
                      widthFactor: 1,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: AnimatedSwitcher(
                          duration: motion.fast,
                          transitionBuilder: (child, animation) =>
                              ScaleTransition(scale: animation, child: child),
                          child: Text(
                            count > 99 ? '99+' : '$count',
                            key: ValueKey<int>(count),
                            style: styles.label.copyWith(
                              color: colors.scannerChrome,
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
      ),
    );
  }
}
