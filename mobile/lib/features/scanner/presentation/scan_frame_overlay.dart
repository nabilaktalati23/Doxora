import 'package:document_app/core/design/components/doxora_scan_frame.dart';
import 'package:document_app/core/image/geometry.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

/// The frame of the identity drawn over the live picture, around the page the
/// finder sees: a dashed frame while it looks, the solid one when a page is
/// found, moving smoothly between answers.
///
/// It listens to [page] alone and sits on its own repaint layer, so a new answer
/// repaints this one widget and nothing else of the screen. With animations
/// turned off (the person's setting) the frame jumps instead of gliding.
class ScanFrameOverlay extends StatefulWidget {
  const ScanFrameOverlay({
    super.key,
    required this.page,
    this.glide = const Duration(milliseconds: 110),
  });

  /// The page in view as fractions of the picture, or null.
  final ValueListenable<Quad?> page;
  final Duration glide;

  @override
  State<ScanFrameOverlay> createState() => _ScanFrameOverlayState();
}

class _ScanFrameOverlayState extends State<ScanFrameOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _glide = AnimationController(
    vsync: this,
    duration: widget.glide,
  );
  List<Offset>? _from;
  List<Offset>? _to;

  @override
  void initState() {
    super.initState();
    _to = _offsets(widget.page.value);
    widget.page.addListener(_onPage);
  }

  @override
  void didUpdateWidget(ScanFrameOverlay old) {
    super.didUpdateWidget(old);
    if (old.page != widget.page) {
      old.page.removeListener(_onPage);
      widget.page.addListener(_onPage);
      _to = _offsets(widget.page.value);
      _from = null;
    }
  }

  @override
  void dispose() {
    widget.page.removeListener(_onPage);
    _glide.dispose();
    super.dispose();
  }

  static List<Offset>? _offsets(Quad? q) =>
      q == null ? null : [for (final p in q.points) Offset(p.$1, p.$2)];

  List<Offset>? _now() {
    final to = _to;
    final from = _from;
    if (to == null || from == null) return to;
    final t = Curves.easeOut.transform(_glide.value);
    return [for (var i = 0; i < 4; i++) Offset.lerp(from[i], to[i], t)!];
  }

  void _onPage() {
    final next = _offsets(widget.page.value);
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    // Glide from where the frame is drawn now, to the new answer; a frame that
    // appears or goes away does so at once.
    _from = (next == null || _to == null || reduce) ? null : _now();
    _to = next;
    if (_from == null) {
      _glide.value = 1;
    } else {
      _glide.forward(from: 0);
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: IgnorePointer(
        child: LayoutBuilder(
          builder: (context, box) {
            final size = box.biggest;
            return AnimatedBuilder(
              animation: _glide,
              builder: (context, _) {
                final corners = _now();
                return DoxoraScanFrame(
                  state: corners == null
                      ? DoxoraScanFrameState.searching
                      : DoxoraScanFrameState.found,
                  corners: corners == null
                      ? null
                      : [
                          for (final c in corners)
                            Offset(c.dx * size.width, c.dy * size.height),
                        ],
                );
              },
            );
          },
        ),
      ),
    );
  }
}
