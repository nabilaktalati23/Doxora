// Parity tests for the generated design tokens (P2-T3, decision D-09).
//
// The token file design-preview/tokens/doxora.tokens.json is the single source
// of truth. These tests read it themselves, with their own code (not the
// generator's), and compare every token with its Dart constant.
//
// To see a test fail on purpose, point it at an edited copy of the token file:
//   DOXORA_TOKENS_JSON=<path to the copy> flutter test test/design
import 'dart:convert';
import 'dart:io';
import 'dart:ui' show Color, FontWeight;

import 'package:document_app/core/design/tokens.g.dart';
import 'package:flutter/animation.dart' show Cubic;
import 'package:flutter/painting.dart' show BoxShadow;
import 'package:flutter_test/flutter_test.dart';

import '../../tool/gen_tokens.dart';

typedef _Check = void Function(String path, Object? actual);

final String _tokensPath =
    Platform.environment['DOXORA_TOKENS_JSON'] ?? kTokensJsonPath;

Map<String, dynamic> _loadTokens() {
  final file = File(_tokensPath);
  if (!file.existsSync()) {
    fail(
      'Token file not found: ${file.absolute.path}. '
      'Run the tests from the mobile/ folder.',
    );
  }
  return (jsonDecode(file.readAsStringSync()) as Map).cast<String, dynamic>();
}

String _normalise(String text) => text.replaceAll('\r\n', '\n');

// ---- the test's own reading of the token file

/// 0xAARRGGBB for #RRGGBB, rgba(r, g, b, a) or a {family.step} reference.
int _argb(String value, Map<String, dynamic> primitive) {
  final ref = RegExp(r'^\{([a-z]+)\.(\d+)\}$').firstMatch(value);
  if (ref != null) {
    return _argb(primitive[ref.group(1)][ref.group(2)] as String, primitive);
  }
  final hex = RegExp(r'^#([0-9A-Fa-f]{6})$').firstMatch(value);
  if (hex != null) return 0xFF000000 | int.parse(hex.group(1)!, radix: 16);
  final rgba = RegExp(r'^rgba\((\d+),(\d+),(\d+),([0-9.]+)\)$')
      .firstMatch(value.replaceAll(' ', ''));
  if (rgba != null) {
    // Flutter's own conversion, not the generator's.
    return Color.fromRGBO(
      int.parse(rgba.group(1)!),
      int.parse(rgba.group(2)!),
      int.parse(rgba.group(3)!),
      double.parse(rgba.group(4)!),
    ).toARGB32();
  }
  fail('The test cannot read the colour "$value".');
}

_Check _isColor(int argb) => (path, actual) {
  expect(actual, isA<Color>(), reason: path);
  expect(
    (actual! as Color).toARGB32(),
    argb,
    reason: '$path: expected 0x${argb.toRadixString(16)}',
  );
};

_Check _isDouble(num expected) => (path, actual) {
  expect(actual, isA<double>(), reason: path);
  expect(actual, expected.toDouble(), reason: path);
};

_Check _isInt(int expected) => (path, actual) {
  expect(actual, isA<int>(), reason: path);
  expect(actual, expected, reason: path);
};

_Check _isDuration(int ms) => (path, actual) {
  expect(actual, isA<Duration>(), reason: path);
  expect((actual! as Duration).inMilliseconds, ms, reason: path);
};

_Check _isString(String expected) => (path, actual) {
  expect(actual, expected, reason: path);
};

_Check _isBool(bool expected) => (path, actual) {
  expect(actual, expected, reason: path);
};

_Check _isWeight(int weight) => (path, actual) {
  expect(actual, isA<FontWeight>(), reason: path);
  expect((actual! as FontWeight).value, weight, reason: path);
};

_Check _isCurve(List<dynamic> points) => (path, actual) {
  expect(actual, isA<Cubic>(), reason: path);
  final c = actual! as Cubic;
  expect(
    <double>[c.a, c.b, c.c, c.d],
    <double>[for (final p in points) (p as num).toDouble()],
    reason: path,
  );
};

_Check _isShadows(List<dynamic> shadows, Map<String, dynamic> primitive) =>
    (path, actual) {
      expect(actual, isA<List<BoxShadow>>(), reason: path);
      final list = actual! as List<BoxShadow>;
      expect(list.length, shadows.length, reason: '$path: shadow count');
      for (var i = 0; i < shadows.length; i++) {
        final s = (shadows[i] as Map).cast<String, dynamic>();
        final label = '$path[$i]';
        expect(
          list[i].color.toARGB32(),
          _argb(s['color'] as String, primitive),
          reason: '$label colour',
        );
        expect(list[i].offset.dx, (s['x'] as num).toDouble(), reason: label);
        expect(list[i].offset.dy, (s['y'] as num).toDouble(), reason: label);
        expect(
          list[i].blurRadius,
          (s['blur'] as num).toDouble(),
          reason: label,
        );
        expect(
          list[i].spreadRadius,
          (s['spread'] as num).toDouble(),
          reason: label,
        );
      }
    };

_Check _isTypeSpec(Map<String, dynamic> spec) => (path, actual) {
  expect(actual, isA<DoxoraTypeSpec>(), reason: path);
  final t = actual! as DoxoraTypeSpec;
  expect(t.size, (spec['size'] as num).toDouble(), reason: '$path.size');
  expect(
    t.lineHeight,
    (spec['lineHeight'] as num).toDouble(),
    reason: '$path.lineHeight',
  );
  expect(t.weight.value, spec['weight'], reason: '$path.weight');
  expect(
    t.letterSpacing,
    (spec['letterSpacing'] as num).toDouble(),
    reason: '$path.letterSpacing',
  );
};

/// Every token the Dart file must contain, keyed by its path in the token
/// file, with the check that proves its value. Parts of the file that are not
/// generated are skipped here, by name, and listed in the comments.
Map<String, _Check> _expectedTokens(Map<String, dynamic> json) {
  final tokens = <String, _Check>{};
  final primitive = (json['primitive'] as Map).cast<String, dynamic>();

  void add(String path, _Check check) {
    expect(tokens.containsKey(path), isFalse, reason: 'duplicate $path');
    tokens[path] = check;
  }

  void numbers(String section, Map<dynamic, dynamic> map) {
    map.forEach((key, value) {
      if ((key as String).startsWith(r'$')) return;
      if (value is! num) fail('$section.$key is not a number: $value');
      add('$section.$key', _isDouble(value));
    });
  }

  for (final section in json.keys) {
    final node = json[section];
    switch (section) {
      // Not generated, on purpose: the file's own metadata, and the logo,
      // wordmark and Android icon geometry (no consumer before P2-T7/P2-T8).
      case r'$meta' || 'brand':
        break;
      case 'primitive':
        primitive.forEach((family, steps) {
          (steps as Map).forEach((step, hex) {
            add('primitive.$family.$step', _isColor(_argb(hex, primitive)));
          });
        });
      case 'color':
        (node as Map).forEach((name, token) {
          for (final mode in const ['light', 'dark']) {
            add(
              'color.$name.$mode',
              _isColor(_argb((token as Map)[mode] as String, primitive)),
            );
          }
        });
      case 'state':
        numbers(section, node as Map);
      case 'spacing':
        numbers(section, node as Map);
      case 'radius':
        numbers(section, node as Map);
      case 'size':
        (node as Map).forEach((key, value) {
          if (value is num) {
            add('size.$key', _isDouble(value));
          } else if (key == 'docThumb') {
            add('size.docThumb.w', _isDouble((value as Map)['w'] as num));
            add('size.docThumb.h', _isDouble(value['h'] as num));
          } else if (key == 'docRatio') {
            final parts = (value as String).split(' / ');
            add(
              'size.docRatio',
              _isDouble(int.parse(parts[0]) / int.parse(parts[1])),
            );
          } else {
            fail('size.$key has a shape this test does not know.');
          }
        });
      case 'typography':
        (node as Map).forEach((key, value) {
          switch (key) {
            // Not generated: licence and bundling notes, scripts, prose rules.
            case 'numerals' || 'turkish':
              break;
            case 'family':
              (value as Map).forEach((familyKey, familyValue) {
                switch (familyKey) {
                  case 'scripts' || 'licence' || 'bundling':
                    break;
                  case 'primary' || 'fallback':
                    add(
                      'typography.family.$familyKey',
                      _isString(familyValue as String),
                    );
                  case 'weights':
                    (familyValue as Map).forEach((name, weight) {
                      add(
                        'typography.family.weights.$name',
                        _isWeight(weight as int),
                      );
                    });
                  default:
                    fail('typography.family.$familyKey is not known here.');
                }
              });
            case 'scale':
              (value as Map).forEach((name, spec) {
                add(
                  'typography.scale.$name',
                  _isTypeSpec((spec as Map).cast<String, dynamic>()),
                );
              });
            case 'arabic':
              (value as Map).forEach((name, v) {
                if ((name as String).startsWith(r'$')) return;
                add(
                  'typography.arabic.$name',
                  v is bool ? _isBool(v) : _isDouble(v as num),
                );
              });
            default:
              fail('typography.$key is not known here.');
          }
        });
      case 'elevation':
        for (final mode in const ['light', 'dark']) {
          ((node as Map)[mode] as Map).forEach((level, shadows) {
            add(
              'elevation.$mode.$level',
              _isShadows(shadows as List, primitive),
            );
          });
        }
      case 'motion':
        (node as Map).forEach((key, value) {
          switch (key) {
            // Not generated: the prose rule for reduced motion.
            case 'reducedMotion':
              break;
            case 'duration':
              (value as Map).forEach((name, ms) {
                if ((name as String).startsWith(r'$')) return;
                add('motion.duration.$name', _isDuration(ms as int));
              });
            case 'easing':
              (value as Map).forEach((name, curve) {
                add(
                  'motion.easing.$name',
                  _isCurve((curve as Map)['curve'] as List),
                );
              });
            case 'timing':
              (value as Map).forEach((name, v) {
                if ((name as String).startsWith(r'$')) return;
                add(
                  'motion.timing.$name',
                  (name == 'staggerMaxItems' || name == 'skeletonPulses')
                      ? _isInt(v as int)
                      : _isDuration(v as int),
                );
              });
            case 'distance':
              (value as Map).forEach((name, v) {
                if ((name as String).startsWith(r'$')) return;
                if (name == 'shake') {
                  add(
                    'motion.distance.shake.amplitude',
                    _isDouble((v as Map)['amplitude'] as num),
                  );
                  add(
                    'motion.distance.shake.cycles',
                    _isInt(v['cycles'] as int),
                  );
                } else {
                  add('motion.distance.$name', _isDouble(v as num));
                }
              });
            default:
              fail('motion.$key is not known here.');
          }
        });
      default:
        fail(
          'The token file has a section "$section" that this test does not '
          'know. Generate it and teach this test, or list it as skipped.',
        );
    }
  }
  return tokens;
}

void main() {
  late Map<String, dynamic> json;
  late Map<String, _Check> expected;

  setUpAll(() {
    json = _loadTokens();
    expected = _expectedTokens(json);
  });

  group('token parity', () {
    test('every token in the token file equals its Dart constant', () {
      final registry = DoxoraTokens.registry;
      var compared = 0;
      expected.forEach((path, check) {
        expect(registry.containsKey(path), isTrue, reason: 'missing: $path');
        check(path, registry[path]);
        compared++;
      });
      // ignore: avoid_print
      print('Token parity: $compared of ${expected.length} tokens equal.');
      expect(compared, expected.length);
      expect(compared, greaterThan(200));
    });

    test('no token is missing from, or invented in, the Dart file', () {
      final fromFile = expected.keys.toSet();
      final fromDart = DoxoraTokens.registry.keys.toSet();
      expect(
        fromFile.difference(fromDart),
        isEmpty,
        reason: 'in the token file but not generated',
      );
      expect(
        fromDart.difference(fromFile),
        isEmpty,
        reason: 'generated but not in the token file',
      );
    });

    test('the Dart file records the token file version', () {
      final meta = (json[r'$meta'] as Map).cast<String, dynamic>();
      expect(DoxoraTokens.sourceVersion, meta['version']);
    });

    test('the generated file is up to date with the token file', () {
      final generated = File('lib/core/design/tokens.g.dart');
      expect(generated.existsSync(), isTrue);
      expect(
        _normalise(generated.readAsStringSync()),
        generateTokens(json),
        reason: 'Run: dart run tool/gen_tokens.dart',
      );
    });

    test('the identity colours are the approved ones', () {
      // Decisions 2 and 3 of the identity: Petrol and Amber. Typed here by
      // hand so a mistake shared by the generator and the comparison above
      // cannot hide.
      expect(DoxoraPalette.petrol700.toARGB32(), 0xFF0E6B73);
      expect(DoxoraPalette.marker500.toARGB32(), 0xFFF7BD2F);
      expect(DoxoraColors.light.brandPrimary, DoxoraPalette.petrol700);
      expect(DoxoraColors.light.accentMarker, DoxoraPalette.marker500);
      expect(DoxoraColors.light.bgCanvas.toARGB32(), 0xFFF2F5F4);
      expect(DoxoraColors.dark.bgCanvas.toARGB32(), 0xFF0A1214);
      expect(DoxoraDurations.fast, const Duration(milliseconds: 120));
      expect(DoxoraEasing.standard, const Cubic(0.2, 0, 0, 1));
    });

    test('the launcher colours in colors.xml equal the tokens', () {
      final xml = File('android/app/src/main/res/values/colors.xml')
          .readAsStringSync();
      int colour(String name) {
        final match = RegExp('<color name="$name">#([0-9A-Fa-f]{6})</color>')
            .firstMatch(xml);
        expect(match, isNotNull, reason: 'colors.xml has no $name');
        return 0xFF000000 | int.parse(match!.group(1)!, radix: 16);
      }

      expect(colour('doxora_petrol'), DoxoraPalette.petrol700.toARGB32());
      expect(colour('doxora_marker'), DoxoraPalette.marker500.toARGB32());
    });
  });

  group('generator', () {
    Map<String, Object?> copyOfTokens() =>
        (jsonDecode(jsonEncode(json)) as Map).cast<String, Object?>();

    test('writes the same text every time', () {
      expect(generateTokens(json), generateTokens(copyOfTokens()));
    });

    test('stops on a section it does not know', () {
      final broken = copyOfTokens()..['zIndex'] = {'modal': 10};
      expect(
        () => generateTokens(broken),
        throwsA(isA<TokenGenerationException>()),
      );
    });

    test('stops on a colour reference that does not exist', () {
      final broken = copyOfTokens();
      (((broken['color']! as Map)['bg.canvas']) as Map)['light'] =
          '{petrol.999}';
      expect(
        () => generateTokens(broken),
        throwsA(isA<TokenGenerationException>()),
      );
    });

    test('stops on a colour value it cannot read', () {
      final broken = copyOfTokens();
      ((broken['primitive']! as Map)['petrol'] as Map)['700'] = '#0E6B7';
      expect(
        () => generateTokens(broken),
        throwsA(isA<TokenGenerationException>()),
      );
    });

    test('stops on a timing value it cannot classify', () {
      final broken = copyOfTokens();
      ((broken['motion']! as Map)['timing'] as Map)['newWait'] = 500;
      expect(
        () => generateTokens(broken),
        throwsA(isA<TokenGenerationException>()),
      );
    });
  });
}
