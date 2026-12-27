import 'dart:math' as math;

import 'package:document_app/core/design/components/doxora_button.dart';
import 'package:document_app/core/design/components/doxora_chip.dart';
import 'package:document_app/core/design/components/doxora_icon_button.dart';
import 'package:document_app/core/design/components/doxora_slider.dart';
import 'package:document_app/core/design/components/doxora_spinner.dart';
import 'package:document_app/core/design/components/doxora_switch.dart';
import 'package:document_app/core/design/components/doxora_snackbar.dart';
import 'package:document_app/core/design/extensions/doxora_colors.dart';
import 'package:document_app/core/design/extensions/doxora_motion.dart';
import 'package:document_app/core/design/extensions/doxora_text.dart';
import 'package:document_app/core/design/icons/doxora_icon.dart';
import 'package:document_app/core/design/icons/doxora_icon_data.dart';
import 'package:document_app/core/design/icons/icons.g.dart';
import 'package:document_app/core/design/motion/doxora_arrival.dart';
import 'package:document_app/core/design/motion/doxora_reveal.dart';
import 'package:document_app/core/design/motion/doxora_state_switcher.dart';
import 'package:document_app/core/design/tokens.g.dart';
import 'package:document_app/core/image/dart/dart_image_processor.dart';
import 'package:document_app/core/image/geometry.dart';
import 'package:document_app/core/image/image_processor.dart';
import 'package:document_app/features/documents/data/document_library.dart';
import 'package:document_app/features/editor/data/storage_thumbnail_store.dart';
import 'package:document_app/features/editor/presentation/pages_screen.dart';
import 'package:document_app/features/scanner/data/camerax_camera_source.dart';
import 'package:document_app/features/scanner/presentation/scan_pages_screen.dart';
import 'package:document_app/features/scanner/presentation/scanner_screen.dart';
import 'package:document_app/features/scanner/domain/camera_source.dart';
import 'package:document_app/features/scanner/presentation/scanner_controller.dart';
import 'package:document_app/features/editor/presentation/crop_frame.dart';
import 'package:document_app/features/editor/presentation/document_editor_controller.dart';
import 'package:document_app/features/editor/presentation/page_face.dart';
import 'package:document_app/features/editor/presentation/page_strip.dart';
import 'package:document_app/features/editor/presentation/pixels_image.dart';
import 'package:document_app/features/export/presentation/open_completion.dart';
import 'package:document_app/features/scanner/domain/scan_page.dart';
import 'package:document_app/features/scanner/presentation/scanner_controls.dart';
import 'package:document_app/l10n/app_localizations.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Opens the editor on the pages of a scanned document, over the screen that
/// opened it. Does nothing if the storage is not open.
Future<void> openDocumentEditor(
  BuildContext context, {
  required DocumentLibrary library,
  required String documentId,
  ImageProcessor processor = const DartImageProcessor(),
  int initialIndex = 0,
  CameraSource Function()? createCamera,
  FinderFactory? createFinder,
}) async {
  try {
    await library.start();
  } catch (_) {
    // Reported by the library's own state.
  }
  final storage = library.storage;
  if (storage == null || !context.mounted) return;
  final controller = DocumentEditorController(
    documentId: documentId,
    repository: storage.pages,
    originalFile: (page) => storage.storage.resolve(page.originalPath),
    processor: processor,
    initialIndex: initialIndex,
    documents: storage.documents,
    thumbnails: StorageThumbnailStore(storage),
  );
  await Navigator.of(context).push<void>(
    MaterialPageRoute<void>(
      fullscreenDialog: true,
      builder: (_) => DocumentEditorScreen(
        controller: controller,
        // The camera for adding and retaking pages: it saves to this scan and
        // comes back here, not to a second editor.
        launcher:
            (
              scanContext, {
              String? appendTo,
              String? replacePageId,
              int? retakeNumber,
            }) => openScanner(
              scanContext,
              createCamera: createCamera ?? CameraXCameraSource.new,
              createFinder: createFinder,
              library: library,
              appendTo: appendTo,
              replacePageId: replacePageId,
              retakeNumber: retakeNumber,
              openEditor: false,
            ),
        onOriginals: (viewContext) => openScanPagesById(
          viewContext,
          library: library,
          documentId: documentId,
        ),
        // Done opens the completion screen; nothing is exported by it.
        onDone: (doneContext) => openCompletion(
          doneContext,
          library: library,
          editor: controller,
          processor: processor,
        ),
      ),
    ),
  );
}

/// The document editor: the pages of a scan, each shown straightened, with the
/// tools to crop and turn it, and a strip of the pages to move between them.
///
/// Every edit is saved to the page as it is made (as parameters on the original
/// photo, which is only read), so leaving, going to another page or closing the
/// app loses nothing. See [DocumentEditorController].
class DocumentEditorScreen extends StatefulWidget {
  const DocumentEditorScreen({
    super.key,
    required this.controller,
    this.launcher,
    this.onOriginals,
    this.onDone,
  });

  /// The editor's state. The screen opens it and lets it go.
  final DocumentEditorController controller;

  /// Opens the camera on this scan for adding and retaking pages; none hides
  /// those on the Pages screen.
  final ScanLauncher? launcher;

  /// Opens the read-only view of the original photos; none hides the action.
  final void Function(BuildContext context)? onOriginals;

  /// Opens the completion screen (Done); none hides the Done button.
  final void Function(BuildContext context)? onDone;

  @override
  State<DocumentEditorScreen> createState() => _DocumentEditorScreenState();
}

class _DocumentEditorScreenState extends State<DocumentEditorScreen> {
  DocumentEditorController get _c => widget.controller;
  late final PageController _pager = PageController(
    initialPage: widget.controller.initialIndex,
  );
  Pt? _loupeAt;
  bool _left = false;

  @override
  void initState() {
    super.initState();
    _c.addListener(_onChanged);
    _c.open();
  }

  @override
  void dispose() {
    _c.removeListener(_onChanged);
    _pager.dispose();
    _c.dispose();
    super.dispose();
  }

  void _openPages() {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (pagesContext) => PagesScreen(
          controller: _c,
          documentId: _c.documentId,
          launcher: widget.launcher,
          onOriginals: widget.onOriginals == null
              ? null
              : () => widget.onOriginals!(pagesContext),
        ),
      ),
    );
  }

  void _onChanged() {
    // The last page was deleted from the Pages screen, which took the scan to the
    // trash: there is nothing to edit, so leave.
    if (_c.documentDeleted && !_left) {
      _left = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) Navigator.of(context).maybePop();
      });
    }
    // The strip or a swipe changed the open page: bring the pager along.
    if (_pager.hasClients &&
        _c.status == EditorStatus.ready &&
        (_pager.page?.round() ?? _c.index) != _c.index) {
      _pager.jumpToPage(_c.index);
    }
    final problem = _c.problem;
    if (problem != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final l10n = AppLocalizations.of(context);
        showDoxoraSnackbar(
          context,
          message: switch (problem) {
            EditorProblem.saveFailed => l10n.editorSaveFailed,
            EditorProblem.pictureFailed => l10n.editorPictureFailed,
            EditorProblem.noPageFound => l10n.editorNoPageFound,
          },
        );
        _c.clearProblem();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = DoxoraColorsTheme.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    return ListenableBuilder(
      listenable: _c,
      builder: (context, _) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: (dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark)
            .copyWith(
              statusBarColor: Colors.transparent,
              systemNavigationBarColor: colors.bgSurface,
            ),
        child: PopScope(
          canPop: !_c.cropping && !_c.looking,
          onPopInvokedWithResult: (didPop, _) {
            if (didPop) return;
            if (_c.cropping) _c.cancelCrop();
            if (_c.looking) _c.cancelLook();
          },
          child: Scaffold(
            backgroundColor: colors.bgCanvas,
            body: SafeArea(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _TopBar(
                    controller: _c,
                    onPages: _openPages,
                    onDone: widget.onDone == null
                        ? null
                        : () => widget.onDone!(context),
                  ),
                  Expanded(child: _body(context)),
                  if (_c.status == EditorStatus.ready)
                    // At large text the panel scrolls instead of taking the
                    // whole screen from the page.
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxHeight: MediaQuery.sizeOf(context).height * 0.5,
                      ),
                      child: SingleChildScrollView(
                        child: _Bottom(controller: _c),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _body(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return switch (_c.status) {
      EditorStatus.loading => const Center(child: DoxoraSpinner()),
      EditorStatus.empty => _Message(text: l10n.scanViewEmpty),
      EditorStatus.failed => _Message(text: l10n.scanViewOpenFailed),
      EditorStatus.ready =>
        _c.cropping
            ? _cropBody(context)
            : _c.looking
            ? _lookBody()
            : _pagerBody(),
    };
  }

  Widget _pagerBody() {
    final colors = DoxoraColorsTheme.of(context);
    return ColoredBox(
      color: colors.scannerChrome,
      child: PageView.builder(
        controller: _pager,
        itemCount: _c.pages.length,
        onPageChanged: _c.select,
        itemBuilder: (context, i) =>
            PageFace(controller: _c, pageId: _c.pages[i].id, number: i + 1),
      ),
    );
  }

  Widget _lookBody() {
    final colors = DoxoraColorsTheme.of(context);
    final picture = _c.lookPreview;
    return ColoredBox(
      color: colors.scannerChrome,
      child: Center(
        // Choosing another filter cross-fades the picture; moving a slider
        // changes it in place (the key is the filter, not the picture).
        child: DoxoraStateSwitcher(
          animateSize: false,
          rise: false,
          alignment: Alignment.center,
          child: KeyedSubtree(
            key: ValueKey<Object>(
              picture == null ? 'waiting' : _c.lookDraft.filter,
            ),
            child: picture == null
                ? DoxoraSpinner(color: colors.scannerOnChrome)
                : Padding(
                    padding: const EdgeInsets.all(DoxoraSpacing.s4),
                    child: PixelsView(
                      rgba: picture.image.rgba,
                      width: picture.image.width,
                      height: picture.image.height,
                    ),
                  ),
          ),
        ),
      ),
    );
  }

  Widget _cropBody(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = DoxoraColorsTheme.of(context);
    final proxy = _c.cropProxy;
    return ColoredBox(
      color: colors.scannerChrome,
      child: proxy == null
          ? const Center(child: DoxoraSpinner())
          : LayoutBuilder(
              builder: (context, constraints) {
                const margin = DoxoraSpacing.s4;
                final box = Size(
                  math.max(0, constraints.maxWidth - 2 * margin),
                  math.max(0, constraints.maxHeight - 2 * margin),
                );
                if (box.width < 1 || box.height < 1) {
                  return const SizedBox.shrink();
                }
                final aspect = _c.aspect;
                var w = box.width, h = w / aspect;
                if (h > box.height) {
                  h = box.height;
                  w = h * aspect;
                }
                return PixelsImage(
                  rgba: proxy.frame.rgba,
                  width: proxy.frame.width,
                  height: proxy.frame.height,
                  builder: (context, image) => Stack(
                    fit: StackFit.expand,
                    children: [
                      Center(
                        child: SizedBox(
                          width: w,
                          height: h,
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              if (image != null)
                                RawImage(image: image, fit: BoxFit.fill),
                              CropFrame(
                                quad: _c.draft,
                                aspect: aspect,
                                onChanged: _c.setDraft,
                                onDragging: (p) => setState(() => _loupeAt = p),
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (_loupeAt == null)
                        PositionedDirectional(
                          top: DoxoraSpacing.s3,
                          end: DoxoraSpacing.s3,
                          child: _CropPreview(picture: _c.cropPreview),
                        ),
                      if (_loupeAt != null)
                        Align(
                          alignment: _loupeAlignment(_loupeAt!),
                          child: Padding(
                            padding: const EdgeInsets.all(DoxoraSpacing.s3),
                            child: CropLoupe(
                              image: image,
                              point: _loupeAt!,
                              displayWidth: w,
                            ),
                          ),
                        )
                      else
                        Align(
                          alignment: Alignment.bottomCenter,
                          child: Padding(
                            padding: const EdgeInsets.all(DoxoraSpacing.s3),
                            child: ScannerHint(
                              found: false,
                              text: _c.detecting
                                  ? l10n.editorDetecting
                                  : l10n.editorCropHint,
                            ),
                          ),
                        ),
                    ],
                  ),
                );
              },
            ),
    );
  }

  /// The loupe sits in the top corner away from the finger, and at the bottom
  /// when the finger is near the top.
  Alignment _loupeAlignment(Pt at) {
    final top = at.$2 > 0.3;
    final left = at.$1 > 0.5;
    return switch ((top, left)) {
      (true, true) => AlignmentDirectional.topStart.resolve(
        Directionality.of(context),
      ),
      (true, false) => AlignmentDirectional.topEnd.resolve(
        Directionality.of(context),
      ),
      (false, true) => AlignmentDirectional.bottomStart.resolve(
        Directionality.of(context),
      ),
      (false, false) => AlignmentDirectional.bottomEnd.resolve(
        Directionality.of(context),
      ),
    };
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = DoxoraColorsTheme.of(context);
    final styles = DoxoraTextTheme.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(DoxoraSpacing.s6),
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: styles.body.copyWith(color: colors.textSecondary),
        ),
      ),
    );
  }
}

/// The top bar: close (or cancel, in the crop), the title with the page number,
/// and Apply in the crop.
class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.controller,
    required this.onPages,
    required this.onDone,
  });

  final DocumentEditorController controller;

  /// Opens the Pages screen (the grid of all the pages).
  final VoidCallback onPages;

  /// Opens the completion screen; null hides the Done button.
  final VoidCallback? onDone;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = DoxoraColorsTheme.of(context);
    final styles = DoxoraTextTheme.of(context);
    final c = controller;
    final ready = c.status == EditorStatus.ready;
    final editing = c.cropping || c.looking;
    return Container(
      constraints: const BoxConstraints(minHeight: DoxoraSizes.appBar),
      padding: const EdgeInsetsDirectional.only(
        start: DoxoraSpacing.s2,
        end: DoxoraSpacing.s3,
      ),
      child: Row(
        children: [
          DoxoraIconButton(
            icon: DoxoraIcons.close,
            semanticLabel: editing ? l10n.actionCancel : l10n.editorClose,
            onPressed: c.cropping
                ? c.cancelCrop
                : c.looking
                ? c.cancelLook
                : () => Navigator.of(context).maybePop(),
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
                    l10n.editorTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: styles.headline.copyWith(color: colors.textPrimary),
                  ),
                ),
                if (ready)
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      l10n.scanViewPageOf(c.index + 1, c.pages.length),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: styles.label.copyWith(color: colors.textSecondary),
                    ),
                  ),
              ],
            ),
          ),
          if (ready && !editing)
            DoxoraIconButton(
              icon: DoxoraIcons.grid,
              semanticLabel: l10n.pagesTitle,
              onPressed: onPages,
            ),
          if (ready && !editing && onDone != null) ...[
            const SizedBox(width: DoxoraSpacing.s1),
            DoxoraButton(
              label: l10n.editorDone,
              size: DoxoraButtonSize.small,
              onPressed: onDone,
            ),
          ],
          if (ready && editing)
            DoxoraButton(
              label: l10n.editorApply,
              size: DoxoraButtonSize.small,
              icon: DoxoraIcons.check,
              onPressed: c.cropping
                  ? (c.detecting ? null : c.applyCrop)
                  : c.applyLook,
            ),
        ],
      ),
    );
  }
}

/// The panel under the page: what the open tool offers, the tools, and the strip
/// of pages.
class _Bottom extends StatelessWidget {
  const _Bottom({required this.controller});

  final DocumentEditorController controller;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = DoxoraColorsTheme.of(context);
    final c = controller;
    final busy = c.cropping || c.looking;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.bgSurface,
        border: Border(top: BorderSide(color: colors.borderSubtle)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // The panel of the tool in use opens, changes and closes smoothly.
          DoxoraStateSwitcher(
            child: KeyedSubtree(
              key: ValueKey<String>(
                c.cropping
                    ? 'crop'
                    : c.looking
                    ? 'look-${c.lookTab.name}'
                    : 'none',
              ),
              child: c.cropping
                  ? _CropOptions(controller: c)
                  : c.looking
                  ? _LookPanel(controller: c)
                  : const SizedBox(width: double.infinity),
            ),
          ),
          Row(
            children: [
              Expanded(
                child: _Tool(
                  icon: DoxoraIcons.crop,
                  label: l10n.editorCrop,
                  active: c.cropping,
                  onTap: busy ? null : c.startCrop,
                ),
              ),
              Expanded(
                child: _Tool(
                  icon: DoxoraIcons.filters,
                  label: l10n.editorFilter,
                  active: c.looking && c.lookTab == LookTab.filter,
                  onTap: c.cropping ? null : () => c.startLook(LookTab.filter),
                ),
              ),
              Expanded(
                child: _Tool(
                  icon: DoxoraIcons.adjust,
                  label: l10n.editorAdjust,
                  active: c.looking && c.lookTab == LookTab.adjust,
                  onTap: c.cropping ? null : () => c.startLook(LookTab.adjust),
                ),
              ),
              Expanded(
                child: _Tool(
                  icon: DoxoraIcons.rotate,
                  label: l10n.editorRotate,
                  active: false,
                  onTap: c.cropping
                      ? c.rotateDraft
                      : c.looking
                      ? null
                      : c.rotateCurrent,
                ),
              ),
            ],
          ),
          DoxoraReveal(
            child: busy
                ? null
                : PageStrip(
                    pages: c.pages,
                    selected: c.index,
                    thumbOf: c.thumbOf,
                    fileOf: c.thumbFileOf,
                    onSelect: c.select,
                  ),
          ),
        ],
      ),
    );
  }
}

/// What the filters and adjustments offer: the filter tiles and the shadow
/// switch, or the sliders and the reset, according to the tool chosen.
class _LookPanel extends StatelessWidget {
  const _LookPanel({required this.controller});

  final DocumentEditorController controller;

  static String _filterName(AppLocalizations l10n, PageFilter f) => switch (f) {
    PageFilter.original => l10n.editorFilterOriginal,
    PageFilter.color => l10n.editorFilterAuto,
    PageFilter.grayscale => l10n.editorFilterGrayscale,
    PageFilter.blackWhite => l10n.editorFilterBlackWhite,
    PageFilter.magicColor => l10n.editorFilterMagic,
  };

  /// A slider's value as the design writes it: a signed whole number.
  static String _signed(double v) {
    final n = (v * 100).round();
    return n > 0 ? '+$n' : '$n';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = controller;
    final draft = c.lookDraft;
    if (c.lookTab == LookTab.filter) {
      // Shadows are handled by Magic Color itself and not used by Original.
      final usesShadows =
          draft.filter != PageFilter.original &&
          draft.filter != PageFilter.magicColor;
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _FilterTiles(controller: c, nameOf: (f) => _filterName(l10n, f)),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: DoxoraSpacing.s3),
            child: DoxoraSwitchRow(
              label: l10n.editorRemoveShadows,
              value: usesShadows
                  ? draft.shadowRemoval
                  : draft.filter == PageFilter.magicColor,
              onChanged: usesShadows ? c.setShadowRemoval : null,
            ),
          ),
        ],
      );
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        DoxoraSpacing.s3,
        DoxoraSpacing.s2,
        DoxoraSpacing.s3,
        DoxoraSpacing.s1,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          DoxoraSliderRow(
            label: l10n.editorBrightness,
            value: draft.brightness,
            min: -1,
            max: 1,
            valueLabel: _signed(draft.brightness),
            onChanged: (v) {
              c.beginInteraction();
              c.setBrightness(v);
            },
            onChangeEnd: (_) => c.endInteraction(),
          ),
          DoxoraSliderRow(
            label: l10n.editorContrast,
            value: draft.contrast,
            min: -1,
            max: 1,
            valueLabel: _signed(draft.contrast),
            onChanged: (v) {
              c.beginInteraction();
              c.setContrast(v);
            },
            onChangeEnd: (_) => c.endInteraction(),
          ),
          DoxoraSliderRow(
            label: l10n.editorSharpness,
            value: draft.sharpness,
            valueLabel: '${(draft.sharpness * 100).round()}',
            onChanged: (v) {
              c.beginInteraction();
              c.setSharpness(v);
            },
            onChangeEnd: (_) => c.endInteraction(),
          ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: DoxoraButton(
              label: l10n.editorResetAdjustments,
              kind: DoxoraButtonKind.text,
              size: DoxoraButtonSize.small,
              icon: DoxoraIcons.rotateL,
              onPressed: c.lookIsDefault ? null : c.resetAdjustments,
            ),
          ),
        ],
      ),
    );
  }
}

/// The page with each filter, as a row of small pictures with their names. The
/// chosen one is outlined. Pressing one shows it on the page above; it is kept
/// only when Apply is pressed.
class _FilterTiles extends StatelessWidget {
  const _FilterTiles({required this.controller, required this.nameOf});

  final DocumentEditorController controller;
  final String Function(PageFilter filter) nameOf;

  static const double _thumbWidth = 64;
  static const double _thumbHeight = 84;

  @override
  Widget build(BuildContext context) {
    final colors = DoxoraColorsTheme.of(context);
    final styles = DoxoraTextTheme.of(context);
    final motion = DoxoraMotionTheme.of(context);
    final c = controller;
    final label = MediaQuery.textScalerOf(context).scale(23);
    return SizedBox(
      height:
          _thumbHeight + 6 + DoxoraSpacing.s1 + 2 * label + DoxoraSpacing.s4,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(
          horizontal: DoxoraSpacing.s3,
          vertical: DoxoraSpacing.s2,
        ),
        itemCount: PageFilter.values.length,
        separatorBuilder: (_, _) => const SizedBox(width: DoxoraSpacing.s2),
        itemBuilder: (context, i) {
          final filter = PageFilter.values[i];
          final selected = c.lookDraft.filter == filter;
          final tile = c.tileOf(filter);
          return Semantics(
            button: true,
            selected: selected,
            label: nameOf(filter),
            excludeSemantics: true,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => c.setLookFilter(filter),
              child: SizedBox(
                width: _thumbWidth + 10,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AnimatedContainer(
                      duration: motion.fast,
                      curve: motion.standard,
                      width: _thumbWidth + 6,
                      height: _thumbHeight + 6,
                      padding: const EdgeInsets.all(2),
                      decoration: BoxDecoration(
                        color: colors.bgSurface,
                        borderRadius: BorderRadius.circular(DoxoraRadius.sm),
                        border: Border.all(
                          color: selected
                              ? colors.brandPrimary
                              : colors.borderSubtle,
                          width: selected ? 3 : 1,
                        ),
                      ),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(
                              DoxoraRadius.sm - 2,
                            ),
                            child: tile == null
                                ? const SizedBox.expand()
                                : PixelsView(
                                    rgba: tile.rgba,
                                    width: tile.width,
                                    height: tile.height,
                                    fit: BoxFit.cover,
                                  ),
                          ),
                          if (selected)
                            PositionedDirectional(
                              top: 2,
                              end: 2,
                              // The tick pops in when the filter is chosen.
                              child: DoxoraArrival(
                                duration: motion.base,
                                child: Container(
                                  width: 20,
                                  height: 20,
                                  decoration: BoxDecoration(
                                    color: colors.brandPrimary,
                                    shape: BoxShape.circle,
                                  ),
                                  child: DoxoraIcon(
                                    DoxoraIcons.check,
                                    size: 14,
                                    color: colors.brandOnPrimary,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: DoxoraSpacing.s1),
                    AnimatedDefaultTextStyle(
                      duration: motion.fast,
                      curve: motion.standard,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: styles.label.copyWith(
                        color: selected
                            ? colors.brandPrimary
                            : colors.textSecondary,
                      ),
                      child: Text(nameOf(filter)),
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

/// What the crop offers: Auto-detect, Full page and Reset crop, in a row that
/// wraps when the text is large. (The small result of the frame is drawn over
/// the photo, where it can be seen while the corners are moved.)
class _CropOptions extends StatelessWidget {
  const _CropOptions({required this.controller});

  final DocumentEditorController controller;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = controller;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        DoxoraSpacing.s3,
        DoxoraSpacing.s3,
        DoxoraSpacing.s3,
        DoxoraSpacing.s1,
      ),
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: LayoutBuilder(
          builder: (context, constraints) {
            // A chip does not wrap its label; at very large text it is made a
            // little smaller instead of running off the screen.
            Widget fit(Widget chip) => ConstrainedBox(
              constraints: BoxConstraints(maxWidth: constraints.maxWidth),
              child: FittedBox(fit: BoxFit.scaleDown, child: chip),
            );
            return Wrap(
              spacing: DoxoraSpacing.s2,
              runSpacing: DoxoraSpacing.s1,
              children: [
                fit(
                  DoxoraChip(
                    label: l10n.editorAutoDetect,
                    selected: c.draftIsAuto,
                    onSelected: c.detecting ? null : (_) => c.autoDetect(),
                  ),
                ),
                fit(
                  DoxoraChip(
                    label: l10n.editorFullPage,
                    selected: false,
                    onSelected: (_) => c.fullPage(),
                  ),
                ),
                fit(
                  DoxoraChip(
                    label: l10n.editorResetCrop,
                    selected: false,
                    onSelected: c.detecting ? null : (_) => c.resetCrop(),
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

/// The straightened result of the frame as it is now, small, in the corner of
/// the photo.
class _CropPreview extends StatelessWidget {
  const _CropPreview({required this.picture});

  final EditorPicture? picture;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = DoxoraColorsTheme.of(context);
    final preview = picture;
    return Semantics(
      image: true,
      label: l10n.editorPreviewLabel,
      child: Container(
        width: 56,
        height: 72,
        decoration: BoxDecoration(
          color: colors.scannerScrim,
          borderRadius: BorderRadius.circular(DoxoraRadius.sm),
          border: Border.all(color: colors.scannerOnChrome, width: 2),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(DoxoraRadius.sm - 2),
          child: preview == null
              ? const SizedBox.expand()
              : PixelsView(
                  rgba: preview.image.rgba,
                  width: preview.image.width,
                  height: preview.image.height,
                ),
        ),
      ),
    );
  }
}

/// A tool of the toolbar: its icon above its name.
class _Tool extends StatelessWidget {
  const _Tool({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  final DoxoraIconData icon;
  final String label;
  final bool active;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = DoxoraColorsTheme.of(context);
    final styles = DoxoraTextTheme.of(context);
    final color = active ? colors.brandPrimary : colors.textSecondary;
    return Semantics(
      button: true,
      selected: active,
      enabled: onTap != null || active,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: AnimatedContainer(
          duration: DoxoraMotionTheme.of(context).fast,
          curve: DoxoraMotionTheme.of(context).standard,
          constraints: const BoxConstraints(
            minHeight: DoxoraSizes.touchTarget + 8,
          ),
          decoration: BoxDecoration(
            border: Border(
              top: BorderSide(
                color: active ? colors.brandPrimary : Colors.transparent,
                width: 3,
              ),
            ),
          ),
          padding: const EdgeInsets.symmetric(vertical: DoxoraSpacing.s2),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DoxoraIcon(icon, color: color, active: active),
              const SizedBox(height: DoxoraSpacing.s1),
              Text(label, style: styles.label.copyWith(color: color)),
            ],
          ),
        ),
      ),
    );
  }
}
