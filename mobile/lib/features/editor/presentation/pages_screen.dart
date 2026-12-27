import 'dart:async';

import 'package:document_app/core/design/components/doxora_icon_button.dart';
import 'package:document_app/core/design/components/doxora_snackbar.dart';
import 'package:document_app/core/design/extensions/doxora_colors.dart';
import 'package:document_app/core/design/extensions/doxora_motion.dart';
import 'package:document_app/core/design/extensions/doxora_text.dart';
import 'package:document_app/core/design/icons/doxora_icon.dart';
import 'package:document_app/core/design/icons/icons.g.dart';
import 'package:document_app/core/design/motion/doxora_appear.dart';
import 'package:document_app/core/design/tokens.g.dart';
import 'package:document_app/features/documents/presentation/files_sheets.dart';
import 'package:document_app/features/editor/presentation/document_editor_controller.dart';
import 'package:document_app/features/editor/presentation/page_face.dart';
import 'package:document_app/features/editor/presentation/pixels_image.dart';
import 'package:document_app/features/scanner/domain/scan_page.dart';
import 'package:document_app/features/scanner/domain/scan_session.dart';
import 'package:document_app/l10n/app_localizations.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Starts the camera on a scan that exists, for the Pages screen: with
/// [appendTo] to add pages, with [replacePageId] (and the page's number) to take
/// one new picture in its place. Returns what was saved, or null.
typedef ScanLauncher = Future<ScanOutcome?> Function(
  BuildContext context, {
  String? appendTo,
  String? replacePageId,
  int? retakeNumber,
});

enum _PageAction { earlier, later, first, last, rotate, replace, delete }

/// All the pages of the scan as a grid, in the order they will have: the place
/// to put them in order, add pages, retake or delete one, and to look through the
/// whole scan.
///
/// A page is moved by **dragging** (hold, lift, drop where the amber bar is) or,
/// without dragging, from the actions of its tile (and the same actions are
/// offered to a screen reader). Moving only changes the order: each page keeps
/// its crop, its look and its original. A deleted page can be brought back with
/// Undo; deleting the last page takes the whole scan to the trash, also with Undo.
/// Page 1 is at the start, so in Arabic at the right.
class PagesScreen extends StatefulWidget {
  const PagesScreen({
    super.key,
    required this.controller,
    required this.documentId,
    this.launcher,
    this.onOriginals,
    this.scrollController,
  });

  final DocumentEditorController controller;
  final String documentId;

  /// Opens the camera for adding and retaking; none means those are not offered.
  final ScanLauncher? launcher;

  /// Opens the read-only view of the original photos; none hides the action.
  final VoidCallback? onOriginals;

  /// The scroll controller of the grid, for a benchmark or a test that scrolls it;
  /// the screen makes its own when there is none.
  final ScrollController? scrollController;

  @override
  State<PagesScreen> createState() => _PagesScreenState();
}

class _PagesScreenState extends State<PagesScreen> {
  DocumentEditorController get _c => widget.controller;
  late final ScrollController _scroll =
      widget.scrollController ?? ScrollController();
  final GlobalKey _gridKey = GlobalKey();
  int? _dragging;
  int? _hover;
  double _autoScroll = 0;
  Timer? _scroller;

  @override
  void dispose() {
    _scroller?.cancel();
    if (widget.scrollController == null) _scroll.dispose();
    super.dispose();
  }

  // Dragging.

  void _dragUpdate(DragUpdateDetails details) {
    final box = _gridKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null) return;
    final y = box.globalToLocal(details.globalPosition).dy;
    const zone = 90.0;
    final next = y < zone
        ? -1.0
        : y > box.size.height - zone
        ? 1.0
        : 0.0;
    if (next == _autoScroll) return;
    _autoScroll = next;
    _scroller?.cancel();
    if (next == 0) return;
    _scroller = Timer.periodic(const Duration(milliseconds: 16), (_) {
      if (!_scroll.hasClients) return;
      final to = (_scroll.offset + _autoScroll * 10).clamp(
        0.0,
        _scroll.position.maxScrollExtent,
      );
      _scroll.jumpTo(to);
    });
  }

  void _dragEnd() {
    _scroller?.cancel();
    _autoScroll = 0;
    setState(() {
      _dragging = null;
      _hover = null;
    });
  }

  Future<void> _drop(int from, int to) async {
    final moved = await _c.movePage(from, to);
    if (moved && mounted) _announceMove(to);
  }

  void _announceMove(int to) {
    final l10n = AppLocalizations.of(context);
    SemanticsService.sendAnnouncement(
      View.of(context),
      l10n.pagesMoved(to + 1),
      Directionality.of(context),
    );
  }

  // Actions of a page.

  Future<void> _act(int index, _PageAction action) async {
    switch (action) {
      case _PageAction.earlier:
        if (await _c.movePageBy(index, -1)) _announceMove(index - 1);
      case _PageAction.later:
        if (await _c.movePageBy(index, 1)) _announceMove(index + 1);
      case _PageAction.first:
        if (await _c.movePage(index, 0)) _announceMove(0);
      case _PageAction.last:
        final last = _c.pages.length - 1;
        if (await _c.movePage(index, last)) _announceMove(last);
      case _PageAction.rotate:
        await _c.rotatePage(index);
      case _PageAction.replace:
        await _replace(index);
      case _PageAction.delete:
        await _delete(index);
    }
  }

  List<SheetAction<_PageAction>> _actionsFor(int index) {
    final l10n = AppLocalizations.of(context);
    final last = _c.pages.length - 1;
    return [
      if (index > 0)
        SheetAction(
          _PageAction.earlier,
          l10n.pagesMoveEarlier,
          DoxoraIcons.drag,
        ),
      if (index < last)
        SheetAction(_PageAction.later, l10n.pagesMoveLater, DoxoraIcons.drag),
      if (index > 0)
        SheetAction(_PageAction.first, l10n.pagesMoveFirst, DoxoraIcons.drag),
      if (index < last)
        SheetAction(_PageAction.last, l10n.pagesMoveLast, DoxoraIcons.drag),
      SheetAction(_PageAction.rotate, l10n.editorRotate, DoxoraIcons.rotate),
      if (widget.launcher != null)
        SheetAction(_PageAction.replace, l10n.pagesReplace, DoxoraIcons.camera),
      SheetAction(
        _PageAction.delete,
        l10n.pagesDeletePage,
        DoxoraIcons.trash,
        destructive: true,
      ),
    ];
  }

  Future<void> _options(int index) async {
    final l10n = AppLocalizations.of(context);
    final action = await showActionsSheet<_PageAction>(
      context,
      title: l10n.scanViewPageNumber(index + 1),
      actions: _actionsFor(index),
    );
    if (action == null || !mounted) return;
    await _act(index, action);
  }

  Future<void> _replace(int index) async {
    final launcher = widget.launcher;
    if (launcher == null || index >= _c.pages.length) return;
    final old = _c.pages[index].id;
    final outcome = await launcher(
      context,
      appendTo: widget.documentId,
      replacePageId: old,
      retakeNumber: index + 1,
    );
    if (outcome == null) return;
    final replacement = await _c.afterReplace(old);
    if (replacement == null || !mounted) return;
    final l10n = AppLocalizations.of(context);
    unawaited(
      showDoxoraSnackbar(
        context,
        message: l10n.pagesReplaced,
        actionLabel: l10n.filesUndo,
        onAction: () => replacement.undo(),
      ),
    );
  }

  Future<void> _add() async {
    final launcher = widget.launcher;
    if (launcher == null) return;
    final outcome = await launcher(context, appendTo: widget.documentId);
    if (outcome != null) await _c.reload();
  }

  Future<void> _delete(int index) async {
    final deletion = await _c.deletePage(index);
    if (deletion == null || !mounted) return;
    final l10n = AppLocalizations.of(context);
    unawaited(
      showDoxoraSnackbar(
        context,
        message: deletion.wholeScan ? l10n.pagesScanDeleted : l10n.pagesDeleted,
        actionLabel: l10n.filesUndo,
        onAction: () => deletion.undo(),
      ),
    );
    // With no page left there is nothing to show here: the editor behind leaves
    // too (it sees that the scan went to the trash).
    if (deletion.wholeScan) Navigator.of(context).maybePop();
  }

  void _openPage(int index) {
    _c.select(index);
    Navigator.of(context).maybePop();
  }

  void _preview() {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => FinalOrderPreview(controller: _c),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = DoxoraColorsTheme.of(context);
    final styles = DoxoraTextTheme.of(context);
    return ListenableBuilder(
      listenable: _c,
      builder: (context, _) {
        final pages = _c.pages;
        return Scaffold(
          backgroundColor: colors.bgCanvas,
          body: SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  constraints: const BoxConstraints(
                    minHeight: DoxoraSizes.appBar,
                  ),
                  padding: const EdgeInsetsDirectional.only(
                    start: DoxoraSpacing.s2,
                    end: DoxoraSpacing.s2,
                  ),
                  child: Row(
                    children: [
                      DoxoraIconButton(
                        icon: DoxoraIcons.back,
                        semanticLabel: MaterialLocalizations.of(context)
                            .backButtonTooltip,
                        onPressed: () => Navigator.of(context).maybePop(),
                      ),
                      const SizedBox(width: DoxoraSpacing.s2),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Semantics(
                              header: true,
                              child: Text(
                                l10n.pagesTitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: styles.headline.copyWith(
                                  color: colors.textPrimary,
                                ),
                              ),
                            ),
                            Semantics(
                              liveRegion: true,
                              child: Text(
                                l10n.pagesCount(pages.length),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: styles.label.copyWith(
                                  color: colors.textSecondary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      DoxoraIconButton(
                        icon: DoxoraIcons.file,
                        semanticLabel: l10n.pagesPreview,
                        onPressed: pages.isEmpty ? null : _preview,
                      ),
                      if (widget.onOriginals != null)
                        DoxoraIconButton(
                          icon: DoxoraIcons.more,
                          semanticLabel: l10n.pagesOriginals,
                          onPressed: widget.onOriginals,
                        ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: DoxoraSpacing.s4,
                    vertical: DoxoraSpacing.s1,
                  ),
                  child: Text(
                    l10n.pagesDragHint,
                    style: styles.label.copyWith(color: colors.textSecondary),
                  ),
                ),
                Expanded(child: _grid(context, pages)),
              ],
            ),
          ),
        );
      },
    );
  }

  /// Which pages have come in already: they come in once, not at every scroll.
  final DoxoraEntranceLedger _entrance = DoxoraEntranceLedger();

  Widget _grid(BuildContext context, List<ScanPage> pages) {
    _entrance.begin(present: [for (final p in pages) p.id]);
    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = DoxoraSpacing.s3;
        final columns = (constraints.maxWidth / 150).floor().clamp(2, 6);
        final tileWidth =
            (constraints.maxWidth - gap * (columns + 1)) / columns;
        final canAdd = widget.launcher != null;
        return GridView.builder(
          key: _gridKey,
          controller: _scroll,
          padding: const EdgeInsets.all(gap),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            mainAxisSpacing: gap,
            crossAxisSpacing: gap,
            childAspectRatio: 0.72,
          ),
          itemCount: pages.length + (canAdd ? 1 : 0),
          itemBuilder: (context, i) {
            if (i == pages.length) return _AddTile(onTap: _add);
            final place = _entrance.claim(pages[i].id);
            return DoxoraAppear(
              key: ValueKey('in-${pages[i].id}'),
              index: place,
              animate: place != null,
              rise: 10,
              child: _tile(context, pages, i, tileWidth),
            );
          },
        );
      },
    );
  }

  Widget _tile(
    BuildContext context,
    List<ScanPage> pages,
    int i,
    double width,
  ) {
    final page = pages[i];
    final tile = _PageTile(
      key: ValueKey(page.id),
      controller: _c,
      page: page,
      number: i + 1,
      onOptions: () => _options(i),
      onTap: () => _openPage(i),
    );
    final marker = _hover == i && _dragging != null && _dragging != i
        ? (_dragging! < i ? _Edge.end : _Edge.start)
        : null;
    return Semantics(
      customSemanticsActions: {
        for (final a in _actionsFor(i))
          CustomSemanticsAction(label: a.label): () => _act(i, a.value),
      },
      child: DragTarget<int>(
        onWillAcceptWithDetails: (details) => details.data != i,
        onMove: (_) {
          if (_hover != i) setState(() => _hover = i);
        },
        onLeave: (_) {
          if (_hover == i) setState(() => _hover = null);
        },
        onAcceptWithDetails: (details) {
          setState(() => _hover = null);
          _drop(details.data, i);
        },
        builder: (context, candidates, rejected) => Stack(
          fit: StackFit.expand,
          children: [
            LongPressDraggable<int>(
              data: i,
              delay: const Duration(milliseconds: 350),
              hapticFeedbackOnStart: true,
              onDragStarted: () => setState(() => _dragging = i),
              onDragUpdate: _dragUpdate,
              onDragEnd: (_) => _dragEnd(),
              onDraggableCanceled: (_, _) => _dragEnd(),
              feedback: _Lifted(
                width: width,
                height: width / 0.72,
                child: _PageTile(
                  controller: _c,
                  page: page,
                  number: i + 1,
                  onOptions: () {},
                  onTap: () {},
                ),
              ),
              childWhenDragging: Opacity(opacity: 0.3, child: tile),
              child: tile,
            ),
            if (marker != null) _DropMarker(edge: marker),
          ],
        ),
      ),
    );
  }
}

enum _Edge { start, end }

/// The tile of the dragged page, lifted: a little larger, with a shadow. With
/// reduced motion it is lifted at once instead of growing.
class _Lifted extends StatelessWidget {
  const _Lifted({
    required this.width,
    required this.height,
    required this.child,
  });

  final double width;
  final double height;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final motion = DoxoraMotionTheme.of(context);
    return IgnorePointer(
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 1, end: 1.06),
        duration: motion.fast,
        curve: motion.standard,
        builder: (context, scale, child) => Transform.scale(
          scale: scale,
          child: Material(
            color: Colors.transparent,
            elevation: 8,
            borderRadius: BorderRadius.circular(DoxoraRadius.md),
            child: SizedBox(width: width, height: height, child: child),
          ),
        ),
        child: child,
      ),
    );
  }
}

/// The amber bar at the side of a tile where the dragged page will land.
class _DropMarker extends StatelessWidget {
  const _DropMarker({required this.edge});

  final _Edge edge;

  @override
  Widget build(BuildContext context) {
    final colors = DoxoraColorsTheme.of(context);
    return PositionedDirectional(
      start: edge == _Edge.start ? -DoxoraSpacing.s2 : null,
      end: edge == _Edge.end ? -DoxoraSpacing.s2 : null,
      top: 0,
      bottom: 0,
      width: 5,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.scannerFrame,
          borderRadius: BorderRadius.circular(3),
        ),
      ),
    );
  }
}

/// One page of the grid: its picture as edited, its number, and the button that
/// opens its actions (the way to move it without dragging).
class _PageTile extends StatelessWidget {
  const _PageTile({
    super.key,
    required this.controller,
    required this.page,
    required this.number,
    required this.onOptions,
    required this.onTap,
  });

  final DocumentEditorController controller;
  final ScanPage page;
  final int number;
  final VoidCallback onOptions;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = DoxoraColorsTheme.of(context);
    final styles = DoxoraTextTheme.of(context);
    final radius = BorderRadius.circular(DoxoraRadius.md);
    final file = controller.thumbFileOf(page);
    final raw = controller.thumbOf(page.id);
    return Stack(
      fit: StackFit.expand,
      children: [
        Semantics(
          button: true,
          label: l10n.scanViewPageNumber(number),
          excludeSemantics: true,
          child: InkWell(
            onTap: onTap,
            borderRadius: radius,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: colors.bgSurface,
                borderRadius: radius,
                border: Border.all(color: colors.borderSubtle),
              ),
              child: ClipRRect(
                borderRadius: radius,
                child: file != null
                    ? Image.file(
                        file,
                        fit: BoxFit.cover,
                        cacheWidth: 300,
                        gaplessPlayback: true,
                        errorBuilder: (_, _, _) => const SizedBox.expand(),
                      )
                    : raw != null
                    ? PixelsView(
                        rgba: raw.image.rgba,
                        width: raw.image.width,
                        height: raw.image.height,
                        fit: BoxFit.cover,
                      )
                    : const SizedBox.expand(),
              ),
            ),
          ),
        ),
        PositionedDirectional(
          start: DoxoraSpacing.s2,
          bottom: DoxoraSpacing.s2,
          child: ExcludeSemantics(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: colors.scannerScrim,
                borderRadius: BorderRadius.circular(DoxoraRadius.full),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: DoxoraSpacing.s2,
                  vertical: DoxoraSpacing.s1,
                ),
                child: Text(
                  '$number',
                  style: styles.label.copyWith(color: colors.scannerOnChrome),
                ),
              ),
            ),
          ),
        ),
        PositionedDirectional(
          top: 0,
          end: 0,
          child: Semantics(
            button: true,
            label: l10n.pagesTileOptions(number),
            excludeSemantics: true,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onOptions,
              child: SizedBox(
                width: DoxoraSizes.touchTarget,
                height: DoxoraSizes.touchTarget,
                child: Center(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: colors.scannerScrim,
                      shape: BoxShape.circle,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(5),
                      child: DoxoraIcon(
                        DoxoraIcons.more,
                        size: 18,
                        color: colors.scannerOnChrome,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// The last place in the grid: the tile that adds pages to the scan.
class _AddTile extends StatelessWidget {
  const _AddTile({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = DoxoraColorsTheme.of(context);
    final styles = DoxoraTextTheme.of(context);
    final radius = BorderRadius.circular(DoxoraRadius.md);
    return Semantics(
      button: true,
      label: l10n.pagesAdd,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: radius,
            border: Border.all(color: colors.brandPrimary, width: 2),
            color: colors.brandPrimaryContainer.withValues(alpha: 0.4),
          ),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DoxoraIcon(
                  DoxoraIcons.plus,
                  size: 32,
                  color: colors.brandPrimary,
                ),
                const SizedBox(height: DoxoraSpacing.s2),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: DoxoraSpacing.s2,
                  ),
                  child: Text(
                    l10n.pagesAdd,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: styles.label.copyWith(color: colors.brandPrimary),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The whole scan, one page at a time, in the order it has now and as edited:
/// the look through before the scan is saved or sent. Swipe to turn the page; the
/// pages go the way the language reads. Read-only.
class FinalOrderPreview extends StatefulWidget {
  const FinalOrderPreview({super.key, required this.controller});

  final DocumentEditorController controller;

  @override
  State<FinalOrderPreview> createState() => _FinalOrderPreviewState();
}

class _FinalOrderPreviewState extends State<FinalOrderPreview> {
  DocumentEditorController get _c => widget.controller;
  // The look through starts at the first page: it is the scan from its start, in
  // the order it has now.
  final PageController _pager = PageController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _c.select(0));
  }

  @override
  void dispose() {
    _pager.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = DoxoraColorsTheme.of(context);
    final styles = DoxoraTextTheme.of(context);
    return ListenableBuilder(
      listenable: _c,
      builder: (context, _) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light.copyWith(
          statusBarColor: Colors.transparent,
          systemNavigationBarColor: colors.scannerChrome,
        ),
        child: Scaffold(
          backgroundColor: colors.scannerChrome,
          appBar: AppBar(
            backgroundColor: colors.scannerChrome,
            foregroundColor: colors.scannerOnChrome,
            elevation: 0,
            scrolledUnderElevation: 0,
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  l10n.pagesPreviewTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: styles.headline.copyWith(
                    color: colors.scannerOnChrome,
                  ),
                ),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    l10n.scanViewPageOf(_c.index + 1, _c.pages.length),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: styles.label.copyWith(
                      color: colors.scannerOnChrome.withValues(alpha: 0.8),
                    ),
                  ),
                ),
              ],
            ),
          ),
          body: SafeArea(
            top: false,
            child: PageView.builder(
              controller: _pager,
              itemCount: _c.pages.length,
              onPageChanged: _c.select,
              itemBuilder: (context, i) => PageFace(
                controller: _c,
                pageId: _c.pages[i].id,
                number: i + 1,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
