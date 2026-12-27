import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

/// A small read-only reader for the parts of a TrueType file that the font
/// tests check: weight, embedding permission, names, glyph coverage and the
/// shaping features of the layout tables. It reads nothing else.
final class FontFile {
  FontFile(this.bytes) : _data = ByteData.sublistView(bytes) {
    final count = _data.getUint16(4);
    for (var i = 0; i < count; i++) {
      final record = 12 + 16 * i;
      final tag = latin1.decode(bytes.sublist(record, record + 4));
      _tables[tag] = _data.getUint32(record + 8);
    }
  }

  factory FontFile.read(String path) => FontFile(File(path).readAsBytesSync());

  final Uint8List bytes;
  final ByteData _data;
  final Map<String, int> _tables = {};

  int _table(String tag) {
    final offset = _tables[tag];
    if (offset == null) throw StateError('The font has no $tag table.');
    return offset;
  }

  /// The table tags in the file.
  Set<String> get tableTags => _tables.keys.toSet();

  /// True for a variable font (it has an `fvar` table).
  bool get isVariable => _tables.containsKey('fvar');

  /// OS/2 `usWeightClass`.
  int get weightClass => _data.getUint16(_table('OS/2') + 4);

  /// OS/2 `fsType`; 0 means the font may be embedded without restriction.
  int get embeddingFlags => _data.getUint16(_table('OS/2') + 8);

  int get glyphCount => _data.getUint16(_table('maxp') + 4);

  /// A name from the `name` table, such as 0 (copyright), 1 (family),
  /// 13 (licence description) or 14 (licence URL).
  String? name(int id) {
    final base = _table('name');
    final count = _data.getUint16(base + 2);
    final stringsAt = base + _data.getUint16(base + 4);
    String? found;
    for (var i = 0; i < count; i++) {
      final record = base + 6 + 12 * i;
      final platform = _data.getUint16(record);
      final language = _data.getUint16(record + 4);
      final nameId = _data.getUint16(record + 6);
      if (nameId != id) continue;
      final length = _data.getUint16(record + 8);
      final start = stringsAt + _data.getUint16(record + 10);
      final raw = bytes.sublist(start, start + length);
      if (platform == 3 || platform == 0) {
        final units = [
          for (var k = 0; k + 1 < raw.length; k += 2)
            (raw[k] << 8) | raw[k + 1],
        ];
        final text = String.fromCharCodes(units);
        if (platform == 3 && language == 0x409) return text;
        found ??= text;
      } else if (platform == 1) {
        found ??= latin1.decode(raw);
      }
    }
    return found;
  }

  /// Every code point the font maps to a glyph.
  Set<int> get codePoints {
    final base = _table('cmap');
    final count = _data.getUint16(base + 2);
    int? chosen;
    for (var i = 0; i < count; i++) {
      final record = base + 4 + 8 * i;
      final platform = _data.getUint16(record);
      final encoding = _data.getUint16(record + 2);
      final offset = base + _data.getUint32(record + 4);
      if ((platform == 3 && encoding == 10) ||
          (platform == 0 && (encoding == 4 || encoding == 6))) {
        chosen = offset;
        break;
      }
      if (chosen == null &&
          ((platform == 3 && encoding == 1) ||
              (platform == 0 && encoding == 3))) {
        chosen = offset;
      }
    }
    if (chosen == null) throw StateError('The font has no Unicode cmap.');
    final format = _data.getUint16(chosen);
    final points = <int>{};
    if (format == 4) {
      final segments = _data.getUint16(chosen + 6) ~/ 2;
      final endsAt = chosen + 14;
      final startsAt = endsAt + 2 * segments + 2;
      for (var s = 0; s < segments; s++) {
        final end = _data.getUint16(endsAt + 2 * s);
        final start = _data.getUint16(startsAt + 2 * s);
        if (start == 0xFFFF) continue;
        for (var c = start; c <= end; c++) {
          points.add(c);
        }
      }
    } else if (format == 12) {
      final groups = _data.getUint32(chosen + 12);
      for (var g = 0; g < groups; g++) {
        final group = chosen + 16 + 12 * g;
        final start = _data.getUint32(group);
        final end = _data.getUint32(group + 4);
        for (var c = start; c <= end; c++) {
          points.add(c);
        }
      }
    } else {
      throw StateError('Unsupported cmap format $format.');
    }
    return points;
  }

  /// The feature tags of a layout table (`GSUB` or `GPOS`), by script tag.
  Map<String, Set<String>> layoutFeatures(String table) {
    if (!_tables.containsKey(table)) return {};
    final base = _table(table);
    final scriptList = base + _data.getUint16(base + 4);
    final featureList = base + _data.getUint16(base + 6);

    // Only the feature tags are needed, in the order of the feature list.
    final featureCount = _data.getUint16(featureList);
    final tags = [
      for (var i = 0; i < featureCount; i++)
        latin1.decode(
          bytes.sublist(featureList + 2 + 6 * i, featureList + 6 + 6 * i),
        ),
    ];

    final result = <String, Set<String>>{};
    final scriptCount = _data.getUint16(scriptList);
    for (var i = 0; i < scriptCount; i++) {
      final record = scriptList + 2 + 6 * i;
      final scriptTag = latin1.decode(bytes.sublist(record, record + 4));
      final script = scriptList + _data.getUint16(record + 4);
      final defaultSystem = _data.getUint16(script);
      final languageCount = _data.getUint16(script + 2);
      final systems = <int>[
        if (defaultSystem != 0) script + defaultSystem,
        for (var k = 0; k < languageCount; k++)
          script + _data.getUint16(script + 4 + 6 * k + 4),
      ];
      final used = <String>{};
      for (final system in systems) {
        final required = _data.getUint16(system + 2);
        final indexCount = _data.getUint16(system + 4);
        if (required != 0xFFFF && required < tags.length) {
          used.add(tags[required]);
        }
        for (var k = 0; k < indexCount; k++) {
          final index = _data.getUint16(system + 6 + 2 * k);
          if (index < tags.length) used.add(tags[index]);
        }
      }
      result[scriptTag] = used;
    }
    return result;
  }
}
