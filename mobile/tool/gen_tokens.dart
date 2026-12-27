// Generates lib/core/design/tokens.g.dart from the Doxora design token file.
//
//   dart run tool/gen_tokens.dart            write the generated file
//   dart run tool/gen_tokens.dart --check    exit 1 if the file is out of date
//
// Needs only the Dart SDK. The token file is the single source of truth
// (decision D-09, docs/decisions/0002-token-source-and-dart-generation.md).
// The generator is strict on purpose: a section, key or value it does not know
// stops the run with a message, so a new token can never be dropped silently.
import 'dart:convert';
import 'dart:io';

/// Where the token file lives, relative to the `mobile/` folder.
const String kTokensJsonPath = '../design-preview/tokens/doxora.tokens.json';

/// Where the generated file is written, relative to the `mobile/` folder.
const String kGeneratedPath = 'lib/core/design/tokens.g.dart';

/// Thrown when the token file has something the generator does not handle.
class TokenGenerationException implements Exception {
  TokenGenerationException(this.message);

  final String message;

  @override
  String toString() => 'TokenGenerationException: $message';
}

/// Returns the full text of `tokens.g.dart` for the given token file content.
String generateTokens(Map<String, Object?> source) =>
    _TokenGenerator(source).generate();

void main(List<String> args) {
  final check = args.contains('--check');
  final unknown = args.where((a) => a != '--check').toList();
  if (unknown.isNotEmpty) {
    stderr.writeln('Unknown argument: ${unknown.join(' ')}');
    exitCode = 64;
    return;
  }

  // The script lives in mobile/tool, so mobile/ is one level up.
  final mobile = File.fromUri(Platform.script).parent.parent.path;
  final jsonFile = File('$mobile/$kTokensJsonPath');
  final outFile = File('$mobile/$kGeneratedPath');
  if (!jsonFile.existsSync()) {
    stderr.writeln('Token file not found: ${jsonFile.path}');
    exitCode = 66;
    return;
  }

  final String text;
  try {
    final decoded = jsonDecode(jsonFile.readAsStringSync());
    text = generateTokens((decoded as Map).cast<String, Object?>());
  } on TokenGenerationException catch (e) {
    stderr.writeln(e);
    exitCode = 1;
    return;
  }

  if (check) {
    final current = outFile.existsSync()
        ? outFile.readAsStringSync().replaceAll('\r\n', '\n')
        : '';
    if (current == text) {
      stdout.writeln('$kGeneratedPath is up to date.');
    } else {
      stderr.writeln(
        '$kGeneratedPath is out of date. Run: dart run tool/gen_tokens.dart',
      );
      exitCode = 1;
    }
    return;
  }

  outFile.parent.createSync(recursive: true);
  outFile.writeAsStringSync(text);
  stdout.writeln(
    'Wrote $kGeneratedPath (${text.split('\n').length - 1} lines).',
  );
}

/// Sections of the token file that are deliberately not generated. The parity
/// test keeps its own list, so the two lists are reviewed together.
const Set<String> _skippedTopLevel = {r'$meta', 'brand'};

const Set<String> _knownTopLevel = {
  'primitive',
  'color',
  'state',
  'typography',
  'spacing',
  'radius',
  'elevation',
  'size',
  'motion',
};

/// Timing keys that are durations in milliseconds, and keys that are counts.
const Set<String> _timingDurations = {
  'captureHold',
  'loaderDelay',
  'pulsePeriod',
  'snackbar',
  'stagger',
};
const Set<String> _timingCounts = {'staggerMaxItems', 'skeletonPulses'};

final RegExp _identifier = RegExp(r'^[a-z][A-Za-z0-9]*$');
final RegExp _reference = RegExp(r'^\{([a-z]+)\.(\d+)\}$');
final RegExp _hexColor = RegExp(r'^#([0-9A-Fa-f]{6})$');
final RegExp _rgbaColor = RegExp(
  r'^rgba\(\s*(\d{1,3})\s*,\s*(\d{1,3})\s*,\s*(\d{1,3})\s*,\s*([0-9.]+)\s*\)$',
);

class _TokenGenerator {
  _TokenGenerator(this.source);

  final Map<String, Object?> source;
  final StringBuffer _out = StringBuffer();
  final List<MapEntry<String, String>> _registry = [];
  final Map<String, Map<String, String>> _palette = {};

  String generate() {
    for (final key in source.keys) {
      if (!_skippedTopLevel.contains(key) && !_knownTopLevel.contains(key)) {
        throw TokenGenerationException(
          'Unknown top-level section "$key". Teach tool/gen_tokens.dart about '
          'it, or add it to the skipped sections.',
        );
      }
    }
    final meta = _map(source[r'$meta'], r'$meta');
    final version = meta['version'];
    if (version is! String) {
      throw TokenGenerationException(r'$meta.version must be a string.');
    }

    _header(version);
    _paletteClass();
    _colorClasses();
    _numberClass(
      className: 'DoxoraStateLayer',
      section: 'state',
      doc:
          'State-layer opacities, painted in the content colour over the '
          'container.',
    );
    _typography();
    _numberClass(
      className: 'DoxoraSpacing',
      section: 'spacing',
      doc:
          'Spacing on a 4 dp grid. The name is `s` plus the step in the '
          'token file.',
      nameOf: (key) => 's$key',
    );
    _numberClass(
      className: 'DoxoraRadius',
      section: 'radius',
      doc: 'Corner radii in dp.',
      uses: _optionalMap(_map(source['radius'], 'radius')[r'$use']),
    );
    _elevation();
    _sizes();
    _motion();
    _registryClass(version);
    return _out.toString();
  }

  // ---- header and registry

  void _header(String version) {
    _out
      ..writeln('// GENERATED CODE - DO NOT EDIT.')
      ..writeln('//')
      ..writeln(
        '// Source: design-preview/tokens/doxora.tokens.json '
        '(version $version).',
      )
      ..writeln(
        '// Generator: tool/gen_tokens.dart. To regenerate, run this '
        'from mobile/:',
      )
      ..writeln('//   dart run tool/gen_tokens.dart')
      ..writeln('//')
      ..writeln(
        '// The formatter leaves this file alone so the output stays '
        'byte for byte the same.',
      )
      ..writeln('// dart format off')
      ..writeln('// ignore_for_file: type=lint')
      ..writeln()
      ..writeln("import 'dart:ui' show Color, FontWeight, Offset;")
      ..writeln()
      ..writeln("import 'package:flutter/animation.dart' show Cubic;")
      ..writeln("import 'package:flutter/painting.dart' show BoxShadow;")
      ..writeln();
  }

  void _registryClass(String version) {
    _out
      ..writeln(
        '/// Every generated token, keyed by its path in the token '
        'file.',
      )
      ..writeln('///')
      ..writeln(
        '/// Screens use the typed classes above. The parity tests '
        'use this map to',
      )
      ..writeln('/// compare each token with the token file.')
      ..writeln('abstract final class DoxoraTokens {')
      ..writeln("  static const String sourceVersion = '$version';")
      ..writeln()
      ..writeln(
        '  static final Map<String, Object> registry = <String, '
        'Object>{',
      );
    for (final entry in _registry) {
      _out.writeln("    ${_string(entry.key)}: ${entry.value},");
    }
    _out
      ..writeln('  };')
      ..writeln('}');
  }

  void _register(String path, String expression) =>
      _registry.add(MapEntry(path, expression));

  // ---- palette and colours

  void _paletteClass() {
    final primitive = _map(source['primitive'], 'primitive');
    _out
      ..writeln(
        '/// The raw brand palette. Screens use [DoxoraColors], which '
        'maps these to roles.',
      )
      ..writeln('abstract final class DoxoraPalette {');
    for (final family in primitive.entries) {
      final steps = _map(family.value, 'primitive.${family.key}');
      _palette[family.key] = {};
      for (final step in steps.entries) {
        final path = 'primitive.${family.key}.${step.key}';
        final value = step.value;
        if (value is! String || !_hexColor.hasMatch(value)) {
          throw TokenGenerationException('$path must be a #RRGGBB colour.');
        }
        final name = _name('${family.key}${step.key}', path);
        _palette[family.key]![step.key] = name;
        _out.writeln('  static const Color $name = ${_color(_argb(value))};');
        _register(path, 'DoxoraPalette.$name');
      }
    }
    _out
      ..writeln('}')
      ..writeln();
  }

  /// A colour expression for a token value: a palette reference, #RRGGBB or
  /// rgba(r, g, b, a).
  String _colorExpression(String value, String path) {
    final ref = _reference.firstMatch(value);
    if (ref != null) {
      final name = _palette[ref.group(1)]?[ref.group(2)];
      if (name == null) {
        throw TokenGenerationException(
          '$path refers to $value, which does not '
          'exist in primitive.',
        );
      }
      return 'DoxoraPalette.$name';
    }
    return _color(_argb(value, path: path));
  }

  void _colorClasses() {
    final colors = _map(source['color'], 'color');
    final names = <String, String>{};
    for (final entry in colors.entries) {
      final token = _map(entry.value, 'color.${entry.key}');
      for (final key in token.keys) {
        if (key != 'light' && key != 'dark' && !key.startsWith(r'$')) {
          throw TokenGenerationException(
            'color.${entry.key} has an unexpected key "$key" (expected light '
            'and dark).',
          );
        }
      }
      names[entry.key] = _camel(entry.key, 'color.${entry.key}');
    }

    _out
      ..writeln('/// The semantic colours of one theme mode.')
      ..writeln('final class DoxoraColorSet {')
      ..writeln('  const DoxoraColorSet({');
    for (final name in names.values) {
      _out.writeln('    required this.$name,');
    }
    _out
      ..writeln('  });')
      ..writeln();
    for (final entry in colors.entries) {
      final token = entry.value as Map;
      _doc(token[r'$description'], indent: '  ');
      _out.writeln('  final Color ${names[entry.key]};');
    }
    _out
      ..writeln('}')
      ..writeln()
      ..writeln('/// The light and dark colour sets.')
      ..writeln('abstract final class DoxoraColors {');
    for (final mode in const ['light', 'dark']) {
      _out.writeln('  static const DoxoraColorSet $mode = DoxoraColorSet(');
      for (final entry in colors.entries) {
        final token = entry.value as Map;
        final path = 'color.${entry.key}.$mode';
        final value = token[mode];
        if (value is! String) {
          throw TokenGenerationException('$path must be a string.');
        }
        _out.writeln(
          '    ${names[entry.key]}: ${_colorExpression(value, path)},',
        );
        _register(path, 'DoxoraColors.$mode.${names[entry.key]}');
      }
      _out.writeln('  );');
      if (mode == 'light') _out.writeln();
    }
    _out
      ..writeln('}')
      ..writeln();
  }

  // ---- typography

  void _typography() {
    final typography = _map(source['typography'], 'typography');
    const known = {'family', 'scale', 'arabic', 'numerals', 'turkish'};
    for (final key in typography.keys) {
      if (!known.contains(key)) {
        throw TokenGenerationException(
          'Unknown key typography.$key. Teach tool/gen_tokens.dart about it.',
        );
      }
    }
    final family = _map(typography['family'], 'typography.family');
    const knownFamily = {
      'primary',
      'fallback',
      'weights',
      'scripts',
      'licence',
      'bundling',
    };
    for (final key in family.keys) {
      if (!knownFamily.contains(key)) {
        throw TokenGenerationException(
          'Unknown key typography.family.$key. Teach tool/gen_tokens.dart '
          'about it.',
        );
      }
    }
    final weights = _map(family['weights'], 'typography.family.weights');
    final scale = _map(typography['scale'], 'typography.scale');
    final arabic = _map(typography['arabic'], 'typography.arabic');

    _out
      ..writeln('/// Font weights, as named in the token file.')
      ..writeln('abstract final class DoxoraFontWeights {');
    for (final w in weights.entries) {
      final path = 'typography.family.weights.${w.key}';
      final value = _int(w.value, path);
      if (value % 100 != 0 || value < 100 || value > 900) {
        throw TokenGenerationException('$path must be 100, 200, ... 900.');
      }
      final name = _name(w.key, path);
      _out.writeln('  static const FontWeight $name = FontWeight.w$value;');
      _register(path, 'DoxoraFontWeights.$name');
    }
    _out
      ..writeln('}')
      ..writeln()
      ..writeln('/// One step of the type scale.')
      ..writeln('///')
      ..writeln(
        '/// [size] and [lineHeight] are in dp. [letterSpacing] is in '
        'em, as in the token',
      )
      ..writeln(
        '/// file and the previews: multiply it by [size] for '
        "Flutter's `TextStyle.letterSpacing`.",
      )
      ..writeln('final class DoxoraTypeSpec {')
      ..writeln('  const DoxoraTypeSpec({')
      ..writeln('    required this.size,')
      ..writeln('    required this.lineHeight,')
      ..writeln('    required this.weight,')
      ..writeln('    required this.letterSpacing,')
      ..writeln('  });')
      ..writeln()
      ..writeln('  final double size;')
      ..writeln('  final double lineHeight;')
      ..writeln('  final FontWeight weight;')
      ..writeln('  final double letterSpacing;')
      ..writeln('}')
      ..writeln()
      ..writeln('/// The font family and the type scale.')
      ..writeln('abstract final class DoxoraTypography {');
    final primary = family['primary'];
    final fallback = family['fallback'];
    if (primary is! String || fallback is! String) {
      throw TokenGenerationException(
        'typography.family.primary and fallback must be strings.',
      );
    }
    _out
      ..writeln('  static const String familyPrimary = ${_string(primary)};')
      ..writeln('  static const String familyFallback = ${_string(fallback)};')
      ..writeln();
    _register('typography.family.primary', 'DoxoraTypography.familyPrimary');
    _register('typography.family.fallback', 'DoxoraTypography.familyFallback');
    for (final step in scale.entries) {
      final path = 'typography.scale.${step.key}';
      final spec = _map(step.value, path);
      for (final key in spec.keys) {
        if (!const {
              'size',
              'lineHeight',
              'weight',
              'letterSpacing',
            }.contains(key) &&
            !key.startsWith(r'$')) {
          throw TokenGenerationException('$path has an unexpected key "$key".');
        }
      }
      final name = _name(step.key, path);
      final weight = _int(spec['weight'], '$path.weight');
      if (weight % 100 != 0 || weight < 100 || weight > 900) {
        throw TokenGenerationException('$path.weight must be 100 to 900.');
      }
      _doc(spec[r'$description'], indent: '  ');
      _out
        ..writeln('  static const DoxoraTypeSpec $name = DoxoraTypeSpec(')
        ..writeln('    size: ${_double(spec['size'], '$path.size')},')
        ..writeln(
          '    lineHeight: ${_double(spec['lineHeight'], '$path.lineHeight')},',
        )
        ..writeln('    weight: FontWeight.w$weight,')
        ..writeln(
          '    letterSpacing: '
          "${_double(spec['letterSpacing'], '$path.letterSpacing')},",
        )
        ..writeln('  );');
      _register(path, 'DoxoraTypography.$name');
    }
    _out
      ..writeln('}')
      ..writeln()
      ..writeln('/// How Arabic text differs from Latin text.')
      ..writeln('abstract final class DoxoraArabic {');
    for (final entry in arabic.entries) {
      if (entry.key.startsWith(r'$')) continue;
      final path = 'typography.arabic.${entry.key}';
      final name = _name(entry.key, path);
      final value = entry.value;
      if (value is bool) {
        _out.writeln('  static const bool $name = $value;');
      } else {
        _out.writeln('  static const double $name = ${_double(value, path)};');
      }
      _register(path, 'DoxoraArabic.$name');
    }
    _out
      ..writeln('}')
      ..writeln();
  }

  // ---- generic number classes

  /// Writes a class of `static const double` values from a flat section.
  void _numberClass({
    required String className,
    required String section,
    required String doc,
    String Function(String key)? nameOf,
    Map<String, Object?>? uses,
  }) {
    final map = _map(source[section], section);
    _out
      ..writeln('/// $doc')
      ..writeln('abstract final class $className {');
    for (final entry in map.entries) {
      if (entry.key.startsWith(r'$')) continue;
      final path = '$section.${entry.key}';
      final name = _name(nameOf?.call(entry.key) ?? entry.key, path);
      _doc(uses?[entry.key], indent: '  ');
      _out.writeln(
        '  static const double $name = '
        '${_double(entry.value, path)};',
      );
      _register(path, '$className.$name');
    }
    _out
      ..writeln('}')
      ..writeln();
  }

  // ---- elevation

  void _elevation() {
    final elevation = _map(source['elevation'], 'elevation');
    for (final key in elevation.keys) {
      if (key != 'light' && key != 'dark' && key != r'$use') {
        throw TokenGenerationException(
          'Unknown key elevation.$key. Teach tool/gen_tokens.dart about it.',
        );
      }
    }
    final light = _map(elevation['light'], 'elevation.light');
    final dark = _map(elevation['dark'], 'elevation.dark');
    if (light.keys.join(',') != dark.keys.join(',')) {
      throw TokenGenerationException(
        'elevation.light and elevation.dark must define the same levels.',
      );
    }
    final uses = _optionalMap(elevation[r'$use']);
    _out
      ..writeln('/// The shadows of one theme mode, one list per level.')
      ..writeln('final class DoxoraElevationSet {')
      ..writeln('  const DoxoraElevationSet({');
    for (final level in light.keys) {
      _out.writeln('    required this.${_name(level, 'elevation.$level')},');
    }
    _out
      ..writeln('  });')
      ..writeln();
    for (final level in light.keys) {
      _doc(uses?[level], indent: '  ');
      _out.writeln('  final List<BoxShadow> ${_name(level, 'elevation')};');
    }
    _out
      ..writeln('}')
      ..writeln()
      ..writeln('/// The light and dark shadow sets.')
      ..writeln('abstract final class DoxoraElevation {');
    for (final mode in const ['light', 'dark']) {
      final levels = mode == 'light' ? light : dark;
      _out.writeln(
        '  static const DoxoraElevationSet $mode = '
        'DoxoraElevationSet(',
      );
      for (final level in levels.entries) {
        final path = 'elevation.$mode.${level.key}';
        final shadows = level.value;
        if (shadows is! List) {
          throw TokenGenerationException('$path must be a list of shadows.');
        }
        final name = _name(level.key, path);
        if (shadows.isEmpty) {
          _out.writeln('    $name: <BoxShadow>[],');
        } else {
          _out.writeln('    $name: <BoxShadow>[');
          for (final shadow in shadows) {
            final s = _map(shadow, path);
            for (final key in s.keys) {
              if (!const {'x', 'y', 'blur', 'spread', 'color'}.contains(key)) {
                throw TokenGenerationException(
                  '$path has an unexpected shadow key "$key".',
                );
              }
            }
            final color = s['color'];
            if (color is! String) {
              throw TokenGenerationException('$path shadow colour missing.');
            }
            _out
              ..writeln('      BoxShadow(')
              ..writeln('        color: ${_color(_argb(color, path: path))},')
              ..writeln(
                '        offset: Offset(${_double(s['x'], path)}, '
                '${_double(s['y'], path)}),',
              )
              ..writeln('        blurRadius: ${_double(s['blur'], path)},')
              ..writeln('        spreadRadius: ${_double(s['spread'], path)},')
              ..writeln('      ),');
          }
          _out.writeln('    ],');
        }
        _register(path, 'DoxoraElevation.$mode.$name');
      }
      _out.writeln('  );');
      if (mode == 'light') _out.writeln();
    }
    _out
      ..writeln('}')
      ..writeln();
  }

  // ---- sizes

  void _sizes() {
    final sizes = _map(source['size'], 'size');
    _out
      ..writeln('/// Component and layout sizes in dp.')
      ..writeln('abstract final class DoxoraSizes {');
    for (final entry in sizes.entries) {
      final path = 'size.${entry.key}';
      final value = entry.value;
      if (value is num) {
        final name = _name(entry.key, path);
        _out.writeln('  static const double $name = ${_double(value, path)};');
        _register(path, 'DoxoraSizes.$name');
      } else if (entry.key == 'docThumb') {
        final thumb = _map(value, path);
        if (thumb.keys.join(',') != 'w,h') {
          throw TokenGenerationException('$path must have exactly w and h.');
        }
        _out
          ..writeln(
            '  static const double docThumbW = '
            '${_double(thumb['w'], '$path.w')};',
          )
          ..writeln(
            '  static const double docThumbH = '
            '${_double(thumb['h'], '$path.h')};',
          );
        _register('$path.w', 'DoxoraSizes.docThumbW');
        _register('$path.h', 'DoxoraSizes.docThumbH');
      } else if (entry.key == 'docRatio') {
        final match = RegExp(r'^(\d+) / (\d+)$').firstMatch('$value');
        if (match == null) {
          throw TokenGenerationException('$path must look like "210 / 297".');
        }
        _out.writeln(
          '  static const double docRatio = '
          '${match.group(1)}.0 / ${match.group(2)}.0;',
        );
        _register(path, 'DoxoraSizes.docRatio');
      } else {
        throw TokenGenerationException(
          'Unknown value at $path. Teach tool/gen_tokens.dart about it.',
        );
      }
    }
    _out
      ..writeln('}')
      ..writeln();
  }

  // ---- motion

  void _motion() {
    final motion = _map(source['motion'], 'motion');
    const known = {'duration', 'easing', 'timing', 'distance', 'reducedMotion'};
    for (final key in motion.keys) {
      if (!known.contains(key)) {
        throw TokenGenerationException(
          'Unknown key motion.$key. Teach tool/gen_tokens.dart about it.',
        );
      }
    }

    final durations = _map(motion['duration'], 'motion.duration');
    final durationUses = _optionalMap(durations[r'$use']);
    _out
      ..writeln('/// The motion duration scale.')
      ..writeln('abstract final class DoxoraDurations {');
    for (final entry in durations.entries) {
      if (entry.key.startsWith(r'$')) continue;
      final path = 'motion.duration.${entry.key}';
      final name = _name(entry.key, path);
      _doc(durationUses?[entry.key], indent: '  ');
      _out.writeln(
        '  static const Duration $name = '
        'Duration(milliseconds: ${_int(entry.value, path)});',
      );
      _register(path, 'DoxoraDurations.$name');
    }
    _out
      ..writeln('}')
      ..writeln();

    final easing = _map(motion['easing'], 'motion.easing');
    _out
      ..writeln('/// The easing curves, as cubic Beziers.')
      ..writeln('abstract final class DoxoraEasing {');
    for (final entry in easing.entries) {
      final path = 'motion.easing.${entry.key}';
      final curve = _map(entry.value, path);
      final points = curve['curve'];
      if (points is! List || points.length != 4) {
        throw TokenGenerationException('$path.curve must have 4 numbers.');
      }
      final name = _name(entry.key, path);
      _doc(curve[r'$use'], indent: '  ');
      _out.writeln(
        '  static const Cubic $name = Cubic('
        '${points.map((p) => _double(p, path)).join(', ')});',
      );
      _register(path, 'DoxoraEasing.$name');
    }
    _out
      ..writeln('}')
      ..writeln();

    final timing = _map(motion['timing'], 'motion.timing');
    _out
      ..writeln('/// Waits and periods that are not animations themselves.')
      ..writeln('abstract final class DoxoraTiming {');
    for (final entry in timing.entries) {
      if (entry.key.startsWith(r'$')) continue;
      final path = 'motion.timing.${entry.key}';
      final name = _name(entry.key, path);
      if (_timingDurations.contains(entry.key)) {
        _out.writeln(
          '  static const Duration $name = '
          'Duration(milliseconds: ${_int(entry.value, path)});',
        );
      } else if (_timingCounts.contains(entry.key)) {
        _out.writeln('  static const int $name = ${_int(entry.value, path)};');
      } else {
        throw TokenGenerationException(
          '$path is new. Say in tool/gen_tokens.dart whether it is a duration '
          'or a count.',
        );
      }
      _register(path, 'DoxoraTiming.$name');
    }
    _out
      ..writeln('}')
      ..writeln()
      ..writeln(
        '/// Distances (dp) and scale factors (unitless) used by '
        'motion.',
      )
      ..writeln('abstract final class DoxoraMotionDistance {');
    final distance = _map(motion['distance'], 'motion.distance');
    for (final entry in distance.entries) {
      if (entry.key.startsWith(r'$')) continue;
      final path = 'motion.distance.${entry.key}';
      if (entry.key == 'shake') {
        final shake = _map(entry.value, path);
        if (shake.keys.join(',') != 'amplitude,cycles') {
          throw TokenGenerationException(
            '$path must have exactly amplitude and cycles.',
          );
        }
        _out
          ..writeln(
            '  static const double shakeAmplitude = '
            '${_double(shake['amplitude'], '$path.amplitude')};',
          )
          ..writeln(
            '  static const int shakeCycles = '
            '${_int(shake['cycles'], '$path.cycles')};',
          );
        _register('$path.amplitude', 'DoxoraMotionDistance.shakeAmplitude');
        _register('$path.cycles', 'DoxoraMotionDistance.shakeCycles');
      } else {
        final name = _name(entry.key, path);
        _out.writeln(
          '  static const double $name = '
          '${_double(entry.value, path)};',
        );
        _register(path, 'DoxoraMotionDistance.$name');
      }
    }
    _out
      ..writeln('}')
      ..writeln();
  }

  // ---- small helpers

  void _doc(Object? text, {required String indent}) {
    if (text is! String || text.isEmpty) return;
    for (final line in text.split('\n')) {
      _out.writeln('$indent/// $line');
    }
  }

  static Map<String, Object?> _map(Object? value, String path) {
    if (value is! Map) {
      throw TokenGenerationException('$path must be an object.');
    }
    return value.cast<String, Object?>();
  }

  static Map<String, Object?>? _optionalMap(Object? value) =>
      value is Map ? value.cast<String, Object?>() : null;

  static String _name(String key, String path) {
    if (!_identifier.hasMatch(key)) {
      throw TokenGenerationException(
        '"$key" (at $path) is not a valid Dart name.',
      );
    }
    return key;
  }

  /// "bg.canvas" becomes "bgCanvas".
  static String _camel(String key, String path) {
    final parts = key.split('.');
    final name =
        parts.first +
        parts.skip(1).map((p) => p[0].toUpperCase() + p.substring(1)).join();
    return _name(name, path);
  }

  static int _int(Object? value, String path) {
    if (value is! int) {
      throw TokenGenerationException('$path must be a whole number.');
    }
    return value;
  }

  static String _double(Object? value, String path) {
    if (value is! num) {
      throw TokenGenerationException('$path must be a number.');
    }
    final text = value.toDouble().toString();
    if (text.contains('e') || text.contains('N') || text.contains('I')) {
      throw TokenGenerationException(
        '$path has a value that cannot be '
        'written as a plain Dart double: $text.',
      );
    }
    return text;
  }

  static String _color(int argb) =>
      'Color(0x${argb.toRadixString(16).toUpperCase().padLeft(8, '0')})';

  /// #RRGGBB or rgba(r, g, b, a) to 0xAARRGGBB (alpha is a * 255, rounded).
  static int _argb(String value, {String path = 'colour'}) {
    final hex = _hexColor.firstMatch(value);
    if (hex != null) return 0xFF000000 | int.parse(hex.group(1)!, radix: 16);
    final rgba = _rgbaColor.firstMatch(value);
    if (rgba != null) {
      final r = int.parse(rgba.group(1)!);
      final g = int.parse(rgba.group(2)!);
      final b = int.parse(rgba.group(3)!);
      final a = double.parse(rgba.group(4)!);
      if (r > 255 || g > 255 || b > 255 || a > 1) {
        throw TokenGenerationException('$path: "$value" is out of range.');
      }
      return ((a * 255).round() << 24) | (r << 16) | (g << 8) | b;
    }
    throw TokenGenerationException(
      '$path: "$value" is not #RRGGBB, rgba(...) or a {family.step} '
      'reference.',
    );
  }

  /// A Dart single-quoted string literal.
  static String _string(String value) {
    final escaped = value
        .replaceAll(r'\', r'\\')
        .replaceAll("'", r"\'")
        .replaceAll(r'$', r'\$')
        .replaceAll('\n', r'\n');
    return "'$escaped'";
  }
}
