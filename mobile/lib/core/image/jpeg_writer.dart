import 'dart:typed_data';

import 'package:image/image.dart' as img;

/// A JPEG of three-byte pixels (red, green, blue).
Uint8List encodeJpegRgb(Uint8List rgb, int width, int height, int quality) {
  final image = img.Image.fromBytes(
    width: width,
    height: height,
    bytes: rgb.buffer,
    bytesOffset: rgb.offsetInBytes,
    numChannels: 3,
  );
  return img.encodeJpg(image, quality: quality);
}

/// A grayscale ramp for one-channel pictures: the package reads a one-channel
/// pixel as red only (value, 0, 0), which would turn every grayscale page red;
/// through this palette each value is the same grey in all three channels.
final img.Palette _grayRamp = () {
  final p = img.PaletteUint8(256, 3);
  for (var i = 0; i < 256; i++) {
    p.setRgb(i, i, i, i);
  }
  return p;
}();

/// A JPEG of one-byte pixels (brightness), grey in every channel. The file
/// carries three components with empty colour, so it is not a third the size of
/// a colour page, but it never has a colour cast.
Uint8List encodeJpegGray(Uint8List gray, int width, int height, int quality) {
  final image = img.Image.fromBytes(
    width: width,
    height: height,
    bytes: gray.buffer,
    bytesOffset: gray.offsetInBytes,
    numChannels: 1,
    palette: _grayRamp,
  );
  return img.encodeJpg(image, quality: quality);
}
