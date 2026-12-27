// The icon generator (P2-T7): it reads path data exactly, and refuses anything
// it does not know, so an icon can never be drawn wrongly without a message.
import 'package:flutter_test/flutter_test.dart';

import '../../tool/gen_icons.dart';

const _css = '''
.ic { fill: none; stroke: currentColor; stroke-width: 1.75; stroke-linecap: round; stroke-linejoin: round; }
.ic .f { fill: transparent; }
.ic.on .f { fill: currentColor; fill-opacity: .22; }
[dir=rtl] .ic.dir { transform: scaleX(-1); }
''';

String _icons(
  String body, {
  String header = '24px grid, 1.75 stroke',
  String viewBox = '0 0 24 24',
}) =>
    '/* Doxora icon set — $header, round caps/joins. */\n'
    'const ICONS = {\n$body\n};\n'
    'function I(n) { return \'<svg viewBox="$viewBox">\'; }\n';

String _generate(
  String body, {
  String css = _css,
  String screens = "const dI = 1;\ndI('a');\n",
  String header = '24px grid, 1.75 stroke',
  String viewBox = '0 0 24 24',
}) => generateIcons(
  iconsJs: _icons(body, header: header, viewBox: viewBox),
  css: css,
  screensJs: screens,
);

Matcher get _refuses => throwsA(isA<IconGenerationException>());

List<List<Object>> _read(String data) => [
  for (final c in parsePathData(data))
    [c.op, ...c.values, if (c.op == 'A') c.large, if (c.op == 'A') c.sweep],
];

void main() {
  group('path data', () {
    test('absolute commands', () {
      expect(_read('M1 2L3 4'), [
        ['M', 1.0, 2.0],
        ['L', 3.0, 4.0],
      ]);
    });

    test('relative commands count from the current point', () {
      expect(_read('m1 2l3 4h1v-2'), [
        ['M', 1.0, 2.0],
        ['L', 4.0, 6.0],
        ['L', 5.0, 6.0],
        ['L', 5.0, 4.0],
      ]);
    });

    test('more pairs after a move are lines', () {
      expect(_read('M0 0 1 1 2 2'), [
        ['M', 0.0, 0.0],
        ['L', 1.0, 1.0],
        ['L', 2.0, 2.0],
      ]);
      expect(_read('m0 0 1 1 1 1'), [
        ['M', 0.0, 0.0],
        ['L', 1.0, 1.0],
        ['L', 2.0, 2.0],
      ]);
    });

    test('numbers written without separators', () {
      expect(_read('M1.5-2L.4.4'), [
        ['M', 1.5, -2.0],
        ['L', 0.4, 0.4],
      ]);
    });

    test('arcs, with the flags and with flags written together', () {
      expect(_read('M0 0a2 2 0 0 1 2 2'), [
        ['M', 0.0, 0.0],
        ['A', 2.0, 2.0, 0.0, 2.0, 2.0, false, true],
      ]);
      expect(_read('M0 0A1 1 0 011 1'), [
        ['M', 0.0, 0.0],
        ['A', 1.0, 1.0, 0.0, 1.0, 1.0, false, true],
      ]);
      expect(_read('M0 0A3 2 30 1 0 4 0')[1], [
        'A',
        3.0,
        2.0,
        30.0,
        4.0,
        0.0,
        true,
        false,
      ]);
    });

    test(
      'an arc with no radius is a line, and an arc to its own start is nothing',
      () {
        expect(_read('M0 0A0 5 0 0 1 3 3'), [
          ['M', 0.0, 0.0],
          ['L', 3.0, 3.0],
        ]);
        expect(_read('M2 2A5 5 0 0 1 2 2'), [
          ['M', 2.0, 2.0],
        ]);
      },
    );

    test('smooth curves mirror the last control point', () {
      expect(_read('M0 0C1 1 2 2 3 3S5 5 6 6')[2], [
        'C',
        4.0,
        4.0,
        5.0,
        5.0,
        6.0,
        6.0,
      ]);
      expect(_read('M0 0Q1 1 2 0T4 0')[2], ['Q', 3.0, -1.0, 4.0, 0.0]);
    });

    test(
      'after a close, relative drawing starts at the start of the shape',
      () {
        expect(_read('M1 1L2 2Zl1 0'), [
          ['M', 1.0, 1.0],
          ['L', 2.0, 2.0],
          ['Z'],
          ['L', 2.0, 1.0],
        ]);
      },
    );

    test('refuses what it cannot read', () {
      expect(() => parsePathData('L1 1'), _refuses, reason: 'no move first');
      expect(
        () => parsePathData('M1 1X2 2'),
        _refuses,
        reason: 'unknown command',
      );
      expect(
        () => parsePathData('M1 1Z5 5'),
        _refuses,
        reason: 'number after a close',
      );
      expect(
        () => parsePathData('M0 0A1 1 0 2 1 1 1'),
        _refuses,
        reason: 'a flag that is not 0 or 1',
      );
      expect(() => parsePathData('M1'), _refuses, reason: 'a missing number');
      expect(() => parsePathData(''), _refuses, reason: 'nothing');
    });
  });

  group('the generated file', () {
    test('has the style of the design files and the icons', () {
      final out = _generate(
        "  a: '<path d=\"M1 2L3 4\"/>',\n  b: '<circle cx=\"5\" cy=\"5\" r=\"2\"/>'",
      );
      expect(out, contains('static const double grid = 24.0;'));
      expect(out, contains('static const double strokeWidth = 1.75;'));
      expect(out, contains('static const double tonalOpacity = 0.22;'));
      expect(out, contains('static final DoxoraIconData a = DoxoraIconData('));
      expect(out, contains('static final DoxoraIconData b = DoxoraIconData('));
      expect(out, contains('..moveTo(1.0, 2.0)'));
      expect(out, contains('..lineTo(3.0, 4.0)'));
      // A circle starts at the right and goes clockwise, as in SVG.
      expect(out, contains('..moveTo(7.0, 5.0)'));
      expect(
        RegExp('arcToPoint')
            .allMatches(out.substring(out.indexOf('DoxoraIconData b')))
            .length,
        2,
      );
      expect(out, contains('static final List<DoxoraIconData> values'));
    });

    test('takes the numbers from the design files, not from the generator', () {
      final out = _generate(
        "  a: '<path d=\"M1 2L3 4\"/>'",
        css: _css.replaceAll('1.75', '2').replaceAll('.22', '.3'),
        header: '24px grid, 2 stroke',
      );
      expect(out, contains('static const double strokeWidth = 2.0;'));
      expect(out, contains('static const double tonalOpacity = 0.3;'));
    });

    test('knows the icons that mirror, from the screens', () {
      final out = _generate(
        "  a: '<path d=\"M1 2L3 4\"/>',\n  b: '<path d=\"M1 2L3 4\"/>'",
      );
      final a = out.substring(
        out.indexOf('DoxoraIconData a'),
        out.indexOf('DoxoraIconData b'),
      );
      final b = out.substring(out.indexOf('DoxoraIconData b'));
      expect(a, contains('mirrorsInRtl: true'));
      expect(
        b.substring(0, b.indexOf('values')),
        isNot(contains('mirrorsInRtl')),
      );
    });

    test('reads fills, strokes, dashes and groups', () {
      final out = _generate(
        "  a: '<path class=\"f\" d=\"M0 0L1 1\"/><g fill=\"currentColor\" stroke=\"none\"><circle cx=\"2\" cy=\"2\" r=\"1\"/></g>"
        "<circle cx=\"9\" cy=\"9\" r=\"4\" stroke-width=\"3\" stroke-dasharray=\"2.35 2.38\" stroke-linecap=\"butt\"/>"
        "<rect x=\"1\" y=\"1\" width=\"6\" height=\"5\" rx=\"1.5\"/><rect x=\"1\" y=\"1\" width=\"2\" height=\"2\"/>'",
      );
      expect(out, contains('fill: DoxoraIconFill.tonal'));
      expect(out, contains('fill: DoxoraIconFill.solid, stroke: false'));
      expect(
        out,
        contains('strokeWidth: 3.0, flatEnds: true, dash: (2.35, 2.38)'),
      );
      expect(RegExp('DoxoraIconShape\\(').allMatches(out).length, 5);
    });

    test('is the same text every time', () {
      const body = "  a: '<path d=\"M1 2a2 2 0 0 1 3 4\"/>'";
      expect(_generate(body), _generate(body));
    });
  });

  group('the generator refuses', () {
    test('an element it does not know', () {
      expect(() => _generate("  a: '<polygon points=\"0,0 1,1\"/>'"), _refuses);
      expect(
        () => _generate("  a: '<line x1=\"0\" y1=\"0\" x2=\"1\" y2=\"1\"/>'"),
        _refuses,
      );
    });

    test('an attribute it does not know', () {
      expect(
        () => _generate("  a: '<path d=\"M1 2L3 4\" opacity=\"0.5\"/>'"),
        _refuses,
      );
      expect(
        () => _generate(
          "  a: '<circle cx=\"1\" cy=\"1\" r=\"1\" transform=\"scale(2)\"/>'",
        ),
        _refuses,
      );
    });

    test('a class, a fill, a stroke or a cap it does not know', () {
      expect(
        () => _generate("  a: '<path class=\"g\" d=\"M1 2L3 4\"/>'"),
        _refuses,
      );
      expect(
        () => _generate("  a: '<path fill=\"red\" d=\"M1 2L3 4\"/>'"),
        _refuses,
      );
      expect(
        () => _generate("  a: '<path stroke=\"red\" d=\"M1 2L3 4\"/>'"),
        _refuses,
      );
      expect(
        () => _generate(
          "  a: '<path stroke-linecap=\"square\" d=\"M1 2L3 4\"/>'",
        ),
        _refuses,
      );
      expect(
        () => _generate(
          "  a: '<path class=\"f\" fill=\"currentColor\" d=\"M1 2L3 4\"/>'",
        ),
        _refuses,
      );
      expect(
        () => _generate("  a: '<path stroke-dasharray=\"2\" d=\"M1 2L3 4\"/>'"),
        _refuses,
      );
    });

    test('markup that is not well formed', () {
      expect(
        () => _generate("  a: '<g><path d=\"M1 2L3 4\"/>'"),
        _refuses,
        reason: 'an open group',
      );
      expect(
        () => _generate("  a: '<path d=\"M1 2L3 4\"/></g>'"),
        _refuses,
        reason: 'a stray close',
      );
      expect(
        () => _generate("  a: 'text<path d=\"M1 2L3 4\"/>'"),
        _refuses,
        reason: 'text',
      );
      expect(() => _generate("  a: ''"), _refuses, reason: 'no shapes');
      expect(
        () => _generate("  a: '<path/>'"),
        _refuses,
        reason: 'a path without data',
      );
    });

    test('a path with an unsupported command', () {
      expect(() => _generate("  a: '<path d=\"M1 2X3 4\"/>'"), _refuses);
    });

    test('a design file that changed under it', () {
      const body = "  a: '<path d=\"M1 2L3 4\"/>'";
      expect(
        () => _generate(
          "  a: '<path d=\"M1 2L3 4\"/>',\n  a: '<path d=\"M1 2L3 4\"/>'",
        ),
        _refuses,
        reason: 'a name twice',
      );
      expect(
        () => _generate('  oops'),
        _refuses,
        reason: 'a line it cannot read',
      );
      expect(
        () => _generate(
          body,
          css: _css.replaceAll('.ic .f { fill: transparent; }', ''),
        ),
        _refuses,
        reason: 'no .f rule',
      );
      expect(
        () => _generate(body, css: _css.replaceAll('round', 'butt')),
        _refuses,
        reason: 'caps are not round',
      );
      expect(
        () => _generate(body, css: _css.replaceAll('scaleX(-1)', 'none')),
        _refuses,
        reason: 'no mirroring',
      );
      expect(
        () => _generate(body, header: '24px grid, 2 stroke'),
        _refuses,
        reason: 'stroke differs from the css',
      );
      expect(
        () => _generate(body, viewBox: '0 0 48 48'),
        _refuses,
        reason: 'grid differs from the viewBox',
      );
      expect(
        () => _generate(body, screens: "dI('missing')"),
        _refuses,
        reason: 'mirrors an unknown icon',
      );
      expect(
        () => generateIcons(iconsJs: 'no icons here', css: _css, screensJs: ''),
        _refuses,
        reason: 'no ICONS object',
      );
    });
  });
}
