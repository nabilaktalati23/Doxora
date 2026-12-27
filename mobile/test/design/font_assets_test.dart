// Tests for the bundled Readex Pro files (P2-T4, decision D-10): what pubspec.yaml
// declares, what is in assets/fonts, and what is inside each font file.
import 'dart:io';

import 'package:document_app/core/design/tokens.g.dart';
import 'package:flutter_test/flutter_test.dart';

import 'font_file.dart';

const String _fontFolder = 'assets/fonts';
const String _licenceFile = 'OFL.txt';

String _fileName(String path) => path.split(RegExp(r'[\\/]')).last;

/// The `weight -> file name` pairs under `fonts:` in pubspec.yaml.
Map<int, String> _declaredFonts(String pubspec) {
  final pairs = RegExp(
    r'^\s*-\s*asset:\s*assets/fonts/(\S+)\s*\r?\n\s*weight:\s*(\d+)',
    multiLine: true,
  ).allMatches(pubspec);
  return {for (final m in pairs) int.parse(m.group(2)!): m.group(1)!};
}

/// Code points a document in Arabic, Turkish or English needs, by purpose.
final Map<String, Set<int>> _requiredCoverage = {
  'Basic Latin': {for (var c = 0x20; c < 0x7F; c++) c},
  'Turkish letters': {for (final c in 'ÇçĞğİıÖöŞşÜü'.runes) c},
  'Arabic letters': {
    for (var c = 0x621; c <= 0x63A; c++) c,
    for (var c = 0x641; c <= 0x64A; c++) c,
  },
  'Arabic marks and tatweel': {for (var c = 0x64B; c <= 0x652; c++) c, 0x640},
  'Arabic punctuation': {0x60C, 0x61B, 0x61F},
  'Arabic-Indic digits': {for (var c = 0x660; c <= 0x669; c++) c},
  'Typographic punctuation': {
    0x2018,
    0x2019,
    0x201C,
    0x201D,
    0x2013,
    0x2014,
    0x2026,
  },
};

void main() {
  late String pubspec;
  late Map<int, String> declared;

  setUpAll(() {
    pubspec = File('pubspec.yaml').readAsStringSync();
    declared = _declaredFonts(pubspec);
  });

  group('pubspec.yaml', () {
    test('declares the family and the four weights of the identity', () {
      final families = RegExp(
        r'^\s*-\s*family:\s*(.+)$',
        multiLine: true,
      ).allMatches(pubspec).map((m) => m.group(1)!.trim()).toList();
      expect(families, [DoxoraTypography.familyPrimary]);
      expect(declared, {
        DoxoraFontWeights.regular.value: 'ReadexPro-Regular.ttf',
        DoxoraFontWeights.medium.value: 'ReadexPro-Medium.ttf',
        DoxoraFontWeights.semibold.value: 'ReadexPro-SemiBold.ttf',
        DoxoraFontWeights.bold.value: 'ReadexPro-Bold.ttf',
      });
    });

    test('bundles the licence as an asset', () {
      expect(pubspec, contains('- $_fontFolder/$_licenceFile'));
    });

    test(
      'has no google_fonts dependency, so nothing downloads at run time',
      () {
        expect(pubspec, isNot(contains('google_fonts')));
        expect(
          File('pubspec.lock').readAsStringSync(),
          isNot(contains('google_fonts')),
        );
      },
    );
  });

  group('files', () {
    test('every declared file exists and the folder holds nothing else', () {
      final onDisk = Directory(_fontFolder)
          .listSync()
          .whereType<File>()
          .map((f) => _fileName(f.path))
          .toSet();
      expect(onDisk, {...declared.values, _licenceFile});
    });

    test('no font file is duplicated or stray', () {
      final fonts = declared.values
          .map((name) => File('$_fontFolder/$name').readAsBytesSync())
          .toList();
      for (var i = 0; i < fonts.length; i++) {
        for (var j = i + 1; j < fonts.length; j++) {
          expect(fonts[i], isNot(fonts[j]), reason: 'two files are identical');
        }
      }
      final stray =
          Directory('.')
              .listSync(recursive: true, followLinks: false)
              .whereType<File>()
              .map((f) => f.path.replaceAll('\\', '/'))
              .where(
                (p) =>
                    !p.contains('/build/') &&
                    !p.contains('/.dart_tool/') &&
                    !p.contains('/.idea/') &&
                    RegExp(
                      r'\.(ttf|otf|woff2?)$',
                      caseSensitive: false,
                    ).hasMatch(p),
              )
              .map(_fileName)
              .toList()
            ..sort();
      expect(stray, declared.values.toList()..sort());
    });

    test('the licence text is the SIL Open Font License 1.1 of Readex Pro', () {
      final text = File('$_fontFolder/$_licenceFile').readAsStringSync();
      expect(text, contains('The Readex Pro Project Authors'));
      expect(text, contains('SIL OPEN FONT LICENSE Version 1.1'));
    });
  });

  group('inside each font file', () {
    late Map<int, FontFile> fonts;

    setUpAll(() {
      fonts = {
        for (final entry in declared.entries)
          entry.key: FontFile.read('$_fontFolder/${entry.value}'),
      };
    });

    test('the weight in the file is the weight declared for it', () {
      for (final entry in fonts.entries) {
        expect(entry.value.weightClass, entry.key, reason: declared[entry.key]);
      }
    });

    test('they are static, embeddable and carry the open licence', () {
      for (final entry in fonts.entries) {
        final file = entry.value;
        final label = declared[entry.key];
        expect(file.isVariable, isFalse, reason: '$label is not static');
        expect(file.embeddingFlags, 0, reason: '$label embedding permission');
        expect(file.name(0), contains('The Readex Pro Project Authors'));
        expect(file.name(13), contains('SIL Open Font License'));
      }
    });

    test('all four cover the same glyphs', () {
      final first = fonts.values.first;
      for (final file in fonts.values) {
        expect(file.glyphCount, first.glyphCount);
        expect(file.codePoints, first.codePoints);
      }
    });

    test('they cover Arabic, Turkish and English text', () {
      for (final entry in fonts.entries) {
        final covered = entry.value.codePoints;
        _requiredCoverage.forEach((purpose, needed) {
          final missing = needed.difference(covered);
          expect(
            missing,
            isEmpty,
            reason:
                '${declared[entry.key]} lacks $purpose: '
                '${missing.map((c) => 'U+${c.toRadixString(16).toUpperCase()}').join(' ')}',
          );
        });
      }
    });

    test('they can join Arabic letters and place Arabic marks', () {
      for (final entry in fonts.entries) {
        final label = declared[entry.key];
        final gsub = entry.value.layoutFeatures('GSUB');
        final gpos = entry.value.layoutFeatures('GPOS');
        expect(
          gsub['arab'],
          containsAll(<String>['init', 'medi', 'fina', 'rlig']),
          reason: '$label: Arabic joining forms and ligatures',
        );
        expect(gpos['arab'], contains('mark'), reason: '$label: Arabic marks');
        expect(gsub['latn'], contains('locl'), reason: '$label: Turkish i');
      }
    });
  });
}
