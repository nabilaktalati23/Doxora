import 'dart:io';

import 'package:document_app/core/design/extensions/doxora_colors.dart';
import 'package:document_app/core/design/extensions/doxora_motion.dart';
import 'package:document_app/core/design/extensions/doxora_text.dart';
import 'package:document_app/core/design/tokens.g.dart';
import 'package:document_app/features/editor/presentation/document_editor_controller.dart';
import 'package:document_app/features/editor/presentation/pixels_image.dart';
import 'package:document_app/features/scanner/domain/scan_page.dart';
import 'package:document_app/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// The pages of the scan as a row of small pictures with their numbers, under
/// the page being edited. The open page is outlined; pressing another opens it.
/// Page 1 is at the start: on the right in Arabic.
class PageStrip extends StatefulWidget {
  const PageStrip({
    super.key,
    required this.pages,
    required this.selected,
    required this.thumbOf,
    required this.onSelect,
    this.fileOf,
  });

  final List<ScanPage> pages;
  final int selected;
  final EditorPicture? Function(String pageId) thumbOf;
  final ValueChanged<int> onSelect;

  /// The saved small picture of a page, when there is one (shown in place of the
  /// one in memory).
  final File? Function(ScanPage page)? fileOf;

  static const double thumbWidth = 56;
  static const double thumbHeight = 72;

  @override
  State<PageStrip> createState() => _PageStripState();
}

class _PageStripState extends State<PageStrip> {
  final Map<int, GlobalKey> _keys = {};

  @override
  void didUpdateWidget(PageStrip old) {
    super.didUpdateWidget(old);
    if (old.selected != widget.selected) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final context = _keys[widget.selected]?.currentContext;
        if (context != null && context.mounted) {
          Scrollable.ensureVisible(
            context,
            alignment: 0.5,
            duration: DoxoraMotionTheme.of(context).base,
          );
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = DoxoraColorsTheme.of(context);
    final styles = DoxoraTextTheme.of(context);
    // The thumbnail, the gap, the number (which grows with the text size) and the
    // padding above and below.
    final numberHeight = MediaQuery.textScalerOf(context).scale(24);
    return SizedBox(
      height:
          PageStrip.thumbHeight +
          6 +
          DoxoraSpacing.s1 +
          numberHeight +
          2 * DoxoraSpacing.s2,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(
          horizontal: DoxoraSpacing.s3,
          vertical: DoxoraSpacing.s2,
        ),
        itemCount: widget.pages.length,
        separatorBuilder: (_, _) => const SizedBox(width: DoxoraSpacing.s2),
        itemBuilder: (context, i) {
          final page = widget.pages[i];
          final selected = i == widget.selected;
          final thumb = widget.thumbOf(page.id);
          return Semantics(
            button: true,
            selected: selected,
            label: l10n.scanViewPageNumber(i + 1),
            excludeSemantics: true,
            child: GestureDetector(
              key: _keys.putIfAbsent(i, GlobalKey.new),
              behavior: HitTestBehavior.opaque,
              onTap: () => widget.onSelect(i),
              child: SizedBox(
                width: PageStrip.thumbWidth + 6,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AnimatedContainer(
                      duration: DoxoraMotionTheme.of(context).fast,
                      curve: DoxoraMotionTheme.of(context).standard,
                      width: PageStrip.thumbWidth + 6,
                      height: PageStrip.thumbHeight + 6,
                      padding: const EdgeInsets.all(2),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(DoxoraRadius.sm),
                        border: Border.all(
                          color: selected
                              ? colors.brandPrimary
                              : colors.borderSubtle,
                          width: selected ? 3 : 1,
                        ),
                        color: colors.bgSurface,
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(
                          DoxoraRadius.sm - 2,
                        ),
                        child: widget.fileOf?.call(page) != null
                            ? Image.file(
                                widget.fileOf!(page)!,
                                fit: BoxFit.cover,
                                cacheWidth: 160,
                                gaplessPlayback: true,
                                errorBuilder: (_, _, _) =>
                                    const SizedBox.expand(),
                              )
                            : thumb == null
                            ? const SizedBox.expand()
                            : PixelsView(
                                rgba: thumb.image.rgba,
                                width: thumb.image.width,
                                height: thumb.image.height,
                                fit: BoxFit.cover,
                              ),
                      ),
                    ),
                    const SizedBox(height: DoxoraSpacing.s1),
                    Text(
                      '${i + 1}',
                      style: styles.label.copyWith(
                        color: selected
                            ? colors.brandPrimary
                            : colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
