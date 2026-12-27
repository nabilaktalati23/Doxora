import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

/// Turns raw RGBA pixels (what the image engine makes) into a [ui.Image] for the
/// screen, once, and gives it to [builder]; null while it is being made. The
/// image is let go when the pixels change or the widget goes away.
class PixelsImage extends StatefulWidget {
  const PixelsImage({
    super.key,
    required this.rgba,
    required this.width,
    required this.height,
    required this.builder,
  });

  final Uint8List rgba;
  final int width;
  final int height;
  final Widget Function(BuildContext context, ui.Image? image) builder;

  @override
  State<PixelsImage> createState() => _PixelsImageState();
}

class _PixelsImageState extends State<PixelsImage> {
  ui.Image? _image;
  int _ticket = 0;

  @override
  void initState() {
    super.initState();
    _decode();
  }

  @override
  void didUpdateWidget(PixelsImage old) {
    super.didUpdateWidget(old);
    if (!identical(old.rgba, widget.rgba) ||
        old.width != widget.width ||
        old.height != widget.height) {
      _decode();
    }
  }

  void _decode() {
    final ticket = ++_ticket;
    ui.decodeImageFromPixels(
      widget.rgba,
      widget.width,
      widget.height,
      ui.PixelFormat.rgba8888,
      (image) {
        if (!mounted || ticket != _ticket) {
          image.dispose();
          return;
        }
        final old = _image;
        setState(() => _image = image);
        // The old picture may still be on screen for this frame.
        WidgetsBinding.instance.addPostFrameCallback((_) => old?.dispose());
      },
    );
  }

  @override
  void dispose() {
    _ticket++;
    _image?.dispose();
    _image = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _image);
}

/// Raw pixels drawn to fit their box, as a picture.
class PixelsView extends StatelessWidget {
  const PixelsView({
    super.key,
    required this.rgba,
    required this.width,
    required this.height,
    this.fit = BoxFit.contain,
  });

  final Uint8List rgba;
  final int width;
  final int height;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    return PixelsImage(
      rgba: rgba,
      width: width,
      height: height,
      builder: (context, image) => image == null
          ? const SizedBox.expand()
          : RawImage(image: image, fit: fit),
    );
  }
}
