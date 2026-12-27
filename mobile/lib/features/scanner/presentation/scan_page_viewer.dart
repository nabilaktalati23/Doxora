import 'dart:io';
import 'dart:math' as math;

import 'package:document_app/core/design/extensions/doxora_colors.dart';
import 'package:document_app/core/design/extensions/doxora_text.dart';
import 'package:document_app/core/design/tokens.g.dart';
import 'package:document_app/features/scanner/domain/scan_page.dart';
import 'package:document_app/l10n/app_localizations.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// One page of a scan in full screen, on the dark of the camera: swipe to the
/// next or the previous page, pinch or double-tap to zoom, and the title says
/// which page it is ("Page 3 of 7"). Read-only.
///
/// The picture is read from the saved file at about twice the width of the
/// screen, enough to read a zoomed page without decoding a whole 12-megapixel
/// capture; only the page shown and its neighbours are built. In right-to-left
/// languages the pages go the other way, and the pictures are never mirrored.
class ScanPageViewer extends StatefulWidget {
  const ScanPageViewer({
    super.key,
    required this.pages,
    required this.fileOf,
    this.initialIndex = 0,
  });

  final List<ScanPage> pages;
  final File Function(ScanPage page) fileOf;
  final int initialIndex;

  @override
  State<ScanPageViewer> createState() => _ScanPageViewerState();
}

class _ScanPageViewerState extends State<ScanPageViewer> {
  late final PageController _controller = PageController(
    initialPage: widget.initialIndex.clamp(0, widget.pages.length - 1),
  );
  late int _index = widget.initialIndex.clamp(0, widget.pages.length - 1);
  bool _zoomed = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = DoxoraColorsTheme.of(context);
    final styles = DoxoraTextTheme.of(context);
    final width = MediaQuery.sizeOf(context).width;
    final ratio = MediaQuery.devicePixelRatioOf(context);
    final decodeWidth = math.min(2400, (width * ratio * 2).round());
    final title = l10n.scanViewPageOf(_index + 1, widget.pages.length);
    return AnnotatedRegion<SystemUiOverlayStyle>(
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
          title: Semantics(
            liveRegion: true,
            child: Text(
              title,
              style: styles.headline.copyWith(color: colors.scannerOnChrome),
            ),
          ),
        ),
        body: SafeArea(
          top: false,
          child: PageView.builder(
            controller: _controller,
            physics: _zoomed ? const NeverScrollableScrollPhysics() : null,
            itemCount: widget.pages.length,
            onPageChanged: (i) => setState(() {
              _index = i;
              _zoomed = false;
            }),
            itemBuilder: (context, i) => _ZoomablePage(
              key: ValueKey(widget.pages[i].id),
              file: widget.fileOf(widget.pages[i]),
              decodeWidth: decodeWidth,
              missing: l10n.scanViewPictureMissing,
              onZoomChanged: (zoomed) {
                if (i == _index && zoomed != _zoomed) {
                  setState(() => _zoomed = zoomed);
                }
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// A page that can be pinched and double-tapped. It reports whether it is
/// zoomed in, so the pager does not take the drag that moves the zoomed page.
class _ZoomablePage extends StatefulWidget {
  const _ZoomablePage({
    super.key,
    required this.file,
    required this.decodeWidth,
    required this.missing,
    required this.onZoomChanged,
  });

  final File file;
  final int decodeWidth;
  final String missing;
  final ValueChanged<bool> onZoomChanged;

  @override
  State<_ZoomablePage> createState() => _ZoomablePageState();
}

class _ZoomablePageState extends State<_ZoomablePage> {
  static const double _doubleTapScale = 2.5;

  final TransformationController _transform = TransformationController();
  Offset _tap = Offset.zero;

  @override
  void initState() {
    super.initState();
    _transform.addListener(_report);
  }

  @override
  void dispose() {
    _transform.removeListener(_report);
    _transform.dispose();
    super.dispose();
  }

  bool get _isZoomed => _transform.value.getMaxScaleOnAxis() > 1.01;

  void _report() => widget.onZoomChanged(_isZoomed);

  void _toggleZoom() {
    if (_isZoomed) {
      _transform.value = Matrix4.identity();
    } else {
      // Zoom in on the point that was tapped.
      final scale = _doubleTapScale;
      final x = -_tap.dx * (scale - 1);
      final y = -_tap.dy * (scale - 1);
      _transform.value = Matrix4.identity()
        ..translateByDouble(x, y, 0, 1)
        ..scaleByDouble(scale, scale, 1, 1);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = DoxoraColorsTheme.of(context);
    final styles = DoxoraTextTheme.of(context);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onDoubleTapDown: (d) => _tap = d.localPosition,
      onDoubleTap: _toggleZoom,
      child: InteractiveViewer(
        transformationController: _transform,
        minScale: 1,
        maxScale: 5,
        child: Center(
          child: Image.file(
            widget.file,
            fit: BoxFit.contain,
            cacheWidth: widget.decodeWidth,
            gaplessPlayback: true,
            errorBuilder: (_, _, _) => Padding(
              padding: const EdgeInsets.all(DoxoraSpacing.s6),
              child: Text(
                widget.missing,
                textAlign: TextAlign.center,
                style: styles.body.copyWith(color: colors.scannerOnChrome),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
