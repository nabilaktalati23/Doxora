import 'dart:math' as math;
import 'dart:typed_data';

import 'package:document_app/core/image/dart/gray_ops.dart';
import 'package:document_app/core/image/image_frame.dart';

/// Black and white: a pixel is ink if it is clearly darker than the average of
/// the pixels around it (a window of about 5% of the page's width), which
/// survives shadows and uneven light where one threshold for the whole page does
/// not.
///
/// The average is taken on a shrunken copy (blocks of about 4 x 4 pixels, one
/// integral image of the small picture) and blended back up, so it costs a
/// fraction of the memory and time of an integral image of the full page.
/// [ratio] is how much darker than its surroundings a pixel must be to be ink.
Uint8List blackAndWhite(
  Uint8List gray,
  int width,
  int height, {
  double ratio = 0.88,
}) {
  final factor = math.max(1, math.min(width, height) ~/ 400);
  final small = shrinkGray(GrayFrame(width, height, gray), factor);
  final sw = small.width, sh = small.height;
  final radius = math.max(2, math.max(15, width ~/ 60) ~/ factor);

  // Integral image of the small picture.
  final iw = sw + 1;
  final integral = Int32List(iw * (sh + 1));
  for (var y = 0; y < sh; y++) {
    var row = 0;
    for (var x = 0; x < sw; x++) {
      row += small.pixels[y * sw + x];
      integral[(y + 1) * iw + x + 1] = integral[y * iw + x + 1] + row;
    }
  }
  final mean = Float32List(sw * sh);
  for (var y = 0; y < sh; y++) {
    final y0 = math.max(0, y - radius), y1 = math.min(sh, y + radius + 1);
    for (var x = 0; x < sw; x++) {
      final x0 = math.max(0, x - radius), x1 = math.min(sw, x + radius + 1);
      final sum =
          integral[y1 * iw + x1] -
          integral[y0 * iw + x1] -
          integral[y1 * iw + x0] +
          integral[y0 * iw + x0];
      mean[y * sw + x] = sum / ((x1 - x0) * (y1 - y0));
    }
  }

  final out = Uint8List(width * height);
  for (var y = 0; y < height; y++) {
    final fy = math.min(sh - 1.001, math.max(0.0, (y + 0.5) / factor - 0.5));
    final y0 = fy.toInt();
    final ay = fy - y0;
    for (var x = 0; x < width; x++) {
      final fx = math.min(sw - 1.001, math.max(0.0, (x + 0.5) / factor - 0.5));
      final x0 = fx.toInt();
      final ax = fx - x0;
      final m =
          mean[y0 * sw + x0] * (1 - ax) * (1 - ay) +
          mean[y0 * sw + x0 + 1] * ax * (1 - ay) +
          mean[(y0 + 1) * sw + x0] * (1 - ax) * ay +
          mean[(y0 + 1) * sw + x0 + 1] * ax * ay;
      out[y * width + x] = gray[y * width + x] < m * ratio ? 0 : 255;
    }
  }
  return out;
}

/// "Magic colour": divides the page by a smooth estimate of the light falling
/// on it, so the paper comes out white and shadows and gradients go, then keeps
/// the colour of what is printed. [rgb] has three bytes a pixel. Returns a new
/// buffer; [evenLightInPlace] changes the one it is given and needs no second
/// buffer for the page.
Uint8List evenLight(Uint8List rgb, int width, int height) {
  final out = Uint8List.fromList(rgb);
  evenLightInPlace(out, width, height);
  return out;
}

/// [evenLight] on [rgb] itself. The light of the whole page is worked out first
/// from the unchanged pixels, then each pixel is divided by it where it stands,
/// so the result is the same as [evenLight]'s.
void evenLightInPlace(Uint8List rgb, int width, int height) {
  const f = 8;
  final sw = width ~/ f, sh = height ~/ f;
  if (sw < 2 || sh < 2) return;
  final small = Uint8List(sw * sh);
  for (var y = 0; y < sh; y++) {
    for (var x = 0; x < sw; x++) {
      var s = 0;
      for (var dy = 0; dy < f; dy++) {
        for (var dx = 0; dx < f; dx++) {
          final i = ((y * f + dy) * width + x * f + dx) * 3;
          s += (rgb[i] * 77 + rgb[i + 1] * 150 + rgb[i + 2] * 29) >> 8;
        }
      }
      small[y * sw + x] = s ~/ (f * f);
    }
  }
  // The paper is the light part of the picture: a local maximum over a window,
  // smoothed.
  const r = 5;
  final lightest = Uint8List(sw * sh);
  for (var y = 0; y < sh; y++) {
    for (var x = 0; x < sw; x++) {
      var m = 0;
      for (var dy = -r; dy <= r; dy++) {
        final yy = y + dy;
        if (yy < 0 || yy >= sh) continue;
        for (var dx = -r; dx <= r; dx++) {
          final xx = x + dx;
          if (xx < 0 || xx >= sw) continue;
          final v = small[yy * sw + xx];
          if (v > m) m = v;
        }
      }
      lightest[y * sw + x] = m;
    }
  }
  final smooth = gaussian5(gaussian5(GrayFrame(sw, sh, lightest))).pixels;

  for (var y = 0; y < height; y++) {
    final fy = math.min(sh - 1.001, math.max(0.0, (y + 0.5) / f - 0.5));
    final y0 = fy.toInt();
    final ay = fy - y0;
    for (var x = 0; x < width; x++) {
      final fx = math.min(sw - 1.001, math.max(0.0, (x + 0.5) / f - 0.5));
      final x0 = fx.toInt();
      final ax = fx - x0;
      final b =
          smooth[y0 * sw + x0] * (1 - ax) * (1 - ay) +
          smooth[y0 * sw + x0 + 1] * ax * (1 - ay) +
          smooth[(y0 + 1) * sw + x0] * (1 - ax) * ay +
          smooth[(y0 + 1) * sw + x0 + 1] * ax * ay;
      final gain = 255 / (b < 40 ? 40 : b);
      final i = (y * width + x) * 3;
      final r0 = rgb[i] * gain, g0 = rgb[i + 1] * gain, b0 = rgb[i + 2] * gain;
      rgb[i] = r0 > 255 ? 255 : r0.toInt();
      rgb[i + 1] = g0 > 255 ? 255 : g0.toInt();
      rgb[i + 2] = b0 > 255 ? 255 : b0.toInt();
    }
  }
}

/// "Colour": keeps the colours and stretches the brightness so that the darkest
/// 1% of the page becomes black and the lightest 1% white (a dull, grey photo of
/// a page comes out crisp). [rgb] has three bytes a pixel. Returns a new buffer;
/// [stretchLevelsInPlace] changes the one it is given.
Uint8List stretchLevels(Uint8List rgb, int width, int height) {
  final out = Uint8List.fromList(rgb);
  stretchLevelsInPlace(out, width, height);
  return out;
}

/// [stretchLevels] on [rgb] itself.
void stretchLevelsInPlace(Uint8List rgb, int width, int height) {
  final hist = Int32List(256);
  var counted = 0;
  final n = width * height;
  final step = math.max(1, n ~/ 60000);
  for (var p = 0; p < n; p += step) {
    final i = p * 3;
    hist[(rgb[i] * 77 + rgb[i + 1] * 150 + rgb[i + 2] * 29) >> 8]++;
    counted++;
  }
  var acc = 0, low = 0, high = 255;
  for (var v = 0; v < 256; v++) {
    acc += hist[v];
    if (acc >= counted * 0.01) {
      low = v;
      break;
    }
  }
  acc = 0;
  for (var v = 255; v >= 0; v--) {
    acc += hist[v];
    if (acc >= counted * 0.01) {
      high = v;
      break;
    }
  }
  if (high - low < 32) {
    return; // already flat: stretching would only add noise
  }
  final lut = Uint8List(256);
  for (var v = 0; v < 256; v++) {
    lut[v] = ((v - low) * 255 / (high - low)).round().clamp(0, 255);
  }
  for (var i = 0; i < rgb.length; i++) {
    rgb[i] = lut[rgb[i]];
  }
}

/// Brightness and contrast, each from -1 to 1 (0 changes nothing), applied in
/// place to bytes of any channel count.
void adjustBrightnessContrast(
  Uint8List pixels, {
  double brightness = 0,
  double contrast = 0,
}) {
  if (brightness == 0 && contrast == 0) return;
  final offset = brightness * 64;
  final factor = math.max(0.1, 1 + contrast);
  final lut = Uint8List(256);
  for (var v = 0; v < 256; v++) {
    lut[v] = ((v - 128) * factor + 128 + offset).round().clamp(0, 255);
  }
  for (var i = 0; i < pixels.length; i++) {
    pixels[i] = lut[pixels[i]];
  }
}

/// One byte a pixel (the brightness the eye sees) from three.
Uint8List rgbToGray(Uint8List rgb) {
  final n = rgb.length ~/ 3;
  final out = Uint8List(n);
  for (var p = 0, i = 0; p < n; p++, i += 3) {
    out[p] = (rgb[i] * 77 + rgb[i + 1] * 150 + rgb[i + 2] * 29) >> 8;
  }
  return out;
}

/// Sharpening by an unsharp mask: each value is pushed away from the average
/// of its 3 x 3 neighbours by [amount] (0 changes nothing, 1 is the strongest
/// the page takes before text starts to show halos). In place, for [channels]
/// bytes a pixel (1 or 3); edges repeat their nearest pixel.
///
/// Only three rows of working memory are used, not a copy of the page: each row
/// is first averaged sideways (from the pixels as they were), and a pixel is
/// written once the rows above and below it have been averaged too, so every
/// average is of the unchanged picture.
void sharpen(
  Uint8List pixels,
  int width,
  int height, {
  required double amount,
  int channels = 3,
}) {
  if (amount <= 0 || width < 3 || height < 3) return;
  final k = amount * 1.5;
  final stride = width * channels;

  void across(int y, Uint8List into) {
    final row = y * stride;
    for (var x = 0; x < width; x++) {
      final x0 = x == 0 ? 0 : x - 1;
      final x1 = x == width - 1 ? x : x + 1;
      for (var c = 0; c < channels; c++) {
        into[x * channels + c] =
            (pixels[row + x0 * channels + c] +
                pixels[row + x * channels + c] +
                pixels[row + x1 * channels + c]) ~/
            3;
      }
    }
  }

  var above = Uint8List(stride);
  var here = Uint8List(stride);
  var below = Uint8List(stride);
  across(0, above); // the row above the first is the first itself
  across(0, here);
  across(1, below);
  for (var y = 0; y < height; y++) {
    final mid = y * stride;
    for (var i = 0; i < stride; i++) {
      final blur = (above[i] + here[i] + below[i]) ~/ 3;
      final v = pixels[mid + i];
      final out = v + ((v - blur) * k).round();
      pixels[mid + i] = out < 0 ? 0 : (out > 255 ? 255 : out);
    }
    // Slide the window one row down: the next row's average is made from the
    // pixels that are still as they were (rows below this one are untouched).
    final recycled = above;
    above = here;
    here = below;
    below = recycled;
    across(y + 2 < height ? y + 2 : height - 1, below);
  }
}

/// Three bytes a pixel to four, opaque (what the screen takes).
Uint8List rgbToRgba(Uint8List rgb) {
  final n = rgb.length ~/ 3;
  final out = Uint8List(n * 4);
  for (var i = 0, j = 0, k = 0; i < n; i++, j += 3, k += 4) {
    out[k] = rgb[j];
    out[k + 1] = rgb[j + 1];
    out[k + 2] = rgb[j + 2];
    out[k + 3] = 255;
  }
  return out;
}

/// One byte a pixel to four, opaque.
Uint8List grayToRgba(Uint8List gray) {
  final out = Uint8List(gray.length * 4);
  for (var i = 0, k = 0; i < gray.length; i++, k += 4) {
    final v = gray[i];
    out[k] = v;
    out[k + 1] = v;
    out[k + 2] = v;
    out[k + 3] = 255;
  }
  return out;
}
