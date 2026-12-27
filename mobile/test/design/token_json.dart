import 'dart:convert';
import 'dart:io';
import 'dart:ui' show Color;

import 'package:flutter_test/flutter_test.dart';

import '../../tool/gen_tokens.dart' show kTokensJsonPath;

/// The token file, read by the test's own code. `DOXORA_TOKENS_JSON` points the
/// tests at an edited copy, to see them fail on purpose.
Map<String, dynamic> loadTokensJson() {
  final path = Platform.environment['DOXORA_TOKENS_JSON'] ?? kTokensJsonPath;
  final file = File(path);
  if (!file.existsSync()) {
    fail('Token file not found: ${file.absolute.path}. Run from mobile/.');
  }
  return (jsonDecode(file.readAsStringSync()) as Map).cast<String, dynamic>();
}

/// 0xAARRGGBB for `#RRGGBB`, `rgba(r, g, b, a)` or a `{family.step}`
/// reference. The alpha of `rgba` is Flutter's own conversion.
int argbOf(String value, Map<String, dynamic> json) {
  final primitive = (json['primitive'] as Map).cast<String, dynamic>();
  final ref = RegExp(r'^\{([a-z]+)\.(\d+)\}$').firstMatch(value);
  if (ref != null) {
    return argbOf(primitive[ref.group(1)][ref.group(2)] as String, json);
  }
  final hex = RegExp(r'^#([0-9A-Fa-f]{6})$').firstMatch(value);
  if (hex != null) return 0xFF000000 | int.parse(hex.group(1)!, radix: 16);
  final rgba = RegExp(r'^rgba\((\d+),(\d+),(\d+),([0-9.]+)\)$')
      .firstMatch(value.replaceAll(' ', ''));
  if (rgba != null) {
    return Color.fromRGBO(
      int.parse(rgba.group(1)!),
      int.parse(rgba.group(2)!),
      int.parse(rgba.group(3)!),
      double.parse(rgba.group(4)!),
    ).toARGB32();
  }
  fail('Cannot read the colour "$value".');
}

/// A semantic colour of the token file, such as `brand.primary`, for `light`
/// or `dark`.
int tokenArgb(Map<String, dynamic> json, String name, String mode) {
  final token = ((json['color'] as Map)[name] as Map?)?.cast<String, dynamic>();
  if (token == null) fail('The token file has no colour "$name".');
  return argbOf(token[mode] as String, json);
}

/// A colour of the raw palette, such as `neutral` and `900`.
int paletteArgb(Map<String, dynamic> json, String family, String step) =>
    argbOf(((json['primitive'] as Map)[family] as Map)[step] as String, json);

/// Every colour the token file defines: the palette and both modes of every
/// semantic colour.
Set<int> allTokenColors(Map<String, dynamic> json) {
  final colors = <int>{};
  (json['primitive'] as Map).forEach((_, steps) {
    (steps as Map).forEach((_, hex) => colors.add(argbOf(hex as String, json)));
  });
  (json['color'] as Map).forEach((name, _) {
    for (final mode in const ['light', 'dark']) {
      colors.add(tokenArgb(json, name as String, mode));
    }
  });
  return colors;
}
