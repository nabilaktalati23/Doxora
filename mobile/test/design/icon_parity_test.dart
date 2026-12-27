// The 48 icons of the Doxora set (P2-T7, decision D-11): the generated Dart is
// the icon set of design-preview/assets/icons.js, shape for shape. The shapes
// are compared with numbers measured by Chrome from the original SVG markup
// (test/design/fixtures/icons_reference.json), an engine other than Flutter's.
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data' show Float64List;
import 'dart:ui' show Path, Rect;

import 'package:document_app/core/design/icons/doxora_icon_data.dart';
import 'package:document_app/core/design/icons/icons.g.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../tool/gen_icons.dart';

/// The names of the icons, typed by hand from icons.js, in its order.
const List<String> _names = [
  'scan',
  'ocr',
  'camera',
  'image',
  'file',
  'merge',
  'split',
  'compress',
  'rotate',
  'rotateL',
  'reorder',
  'extract',
  'img2pdf',
  'pdf2img',
  'searchPdf',
  'search',
  'sliders',
  'more',
  'close',
  'back',
  'chev',
  'chevDown',
  'check',
  'flash',
  'auto',
  'share',
  'copy',
  'download',
  'edit',
  'trash',
  'home',
  'tools',
  'folder',
  'gear',
  'lock',
  'plus',
  'sort',
  'grid',
  'list',
  'crop',
  'adjust',
  'filters',
  'drag',
  'globe',
  'alert',
  'checkCircle',
  'moon',
  'sun',
];

/// Length and tight bounds of a path, found by walking along it.
({double length, Rect bounds}) _measure(Path path) {
  // Path metrics are coarse at the size of the grid: measure a larger copy.
  const scale = 50.0;
  final larger = path.transform(
    Float64List.fromList(<double>[
      scale, 0, 0, 0, //
      0, scale, 0, 0, //
      0, 0, 1, 0, //
      0, 0, 0, 1,
    ]),
  );
  var length = 0.0;
  var minX = double.infinity, minY = double.infinity;
  var maxX = -double.infinity, maxY = -double.infinity;
  for (final contour in larger.computeMetrics()) {
    length += contour.length / scale;
    final steps = math.max(2, (contour.length / scale * 40).ceil());
    for (var i = 0; i <= steps; i++) {
      final p =
          contour.getTangentForOffset(contour.length * i / steps)!.position /
          scale;
      minX = math.min(minX, p.dx);
      maxX = math.max(maxX, p.dx);
      minY = math.min(minY, p.dy);
      maxY = math.max(maxY, p.dy);
    }
  }
  return (length: length, bounds: Rect.fromLTRB(minX, minY, maxX, maxY));
}

void main() {
  late Map<String, dynamic> reference;
  setUpAll(() {
    reference = (jsonDecode(
      File('test/design/fixtures/icons_reference.json').readAsStringSync(),
    ) as Map).cast<String, dynamic>();
  });

  group('the set', () {
    test('has the 48 icons of the design file, by name and in order', () {
      expect(DoxoraIcons.values.map((i) => i.name).toList(), _names);
      expect(DoxoraIcons.values.length, 48);
      expect(DoxoraIcons.values.map((i) => i.name).toSet().length, 48);
    });

    test(
      'the names in the design file are the same (read by the test itself)',
      () {
        final source = File('../design-preview/assets/icons.js')
            .readAsStringSync();
        final block = source.substring(
          source.indexOf('const ICONS'),
          source.indexOf('\n};'),
        );
        final inFile = RegExp(
          r"^  (\w+): '",
          multiLine: true,
        ).allMatches(block).map((m) => m.group(1)).toList();
        expect(inFile, _names);
      },
    );

    test('the special icons are the ones the design names, typed by hand', () {
      List<String> where(bool Function(DoxoraIconData) test) =>
          DoxoraIcons.values.where(test).map((i) => i.name).toList();
      // Mirror in right to left (used through dI(...) in the screens).
      expect(where((i) => i.mirrorsInRtl), ['back', 'chev']);
      // Filled when active (class "f").
      expect(
        where((i) => i.shapes.any((s) => s.fill == DoxoraIconFill.tonal)),
        ['home', 'tools', 'folder', 'lock'],
      );
      // Solid shapes (fill="currentColor").
      expect(
        where((i) => i.shapes.any((s) => s.fill == DoxoraIconFill.solid)),
        ['more', 'list', 'adjust', 'drag'],
      );
      // Dashed ring.
      expect(where((i) => i.shapes.any((s) => s.dash != null)), ['gear']);
      expect(DoxoraIcons.gear.shapes.last.dash, (2.35, 2.38));
      expect(DoxoraIcons.gear.shapes.last.strokeWidth, 3);
      expect(DoxoraIcons.gear.shapes.last.flatEnds, isTrue);
    });

    test('the style of the set is the one of the design (typed by hand)', () {
      expect(DoxoraIconStyle.grid, 24);
      expect(DoxoraIconStyle.strokeWidth, 1.75);
      expect(DoxoraIconStyle.tonalOpacity, 0.22);
      // And it is what doxora.css says, read by the test itself.
      final css = File('../design-preview/assets/doxora.css')
          .readAsStringSync();
      expect(css, contains('stroke-width: 1.75'));
      expect(css, contains('fill-opacity: .22'));
    });

    test('the generated file is what the generator writes today', () {
      String read(String path) =>
          File(path)
              .readAsStringSync()
              .replaceAll('\r\n', '\n')
              .replaceFirst('﻿', '');
      final generated = read('lib/core/design/icons/icons.g.dart');
      expect(
        generated,
        generateIcons(
          iconsJs: read('../design-preview/assets/icons.js'),
          css: read('../design-preview/assets/doxora.css'),
          screensJs: read('../design-preview/assets/screens.js'),
        ),
        reason: 'Run: dart run tool/gen_icons.dart',
      );
    });
  });

  group('the shapes against what Chrome measured from the original SVG', () {
    test('the reference covers the same 48 icons and 102 shapes', () {
      final icons = (reference['icons'] as Map).cast<String, dynamic>();
      expect(icons.keys.toList(), _names);
      final shapes = icons.values.fold<int>(
        0,
        (n, i) => n + ((i as Map)['shapes'] as List).length,
      );
      expect(shapes, 102);
      expect(
        DoxoraIcons.values.fold<int>(0, (n, i) => n + i.shapes.length),
        102,
      );
    });

    test('every icon has the same shapes, with the same lengths', () {
      final icons = (reference['icons'] as Map).cast<String, dynamic>();
      var worst = 0.0;
      var worstWhere = '';
      for (final icon in DoxoraIcons.values) {
        final measured = ((icons[icon.name] as Map)['shapes'] as List)
            .cast<Map<String, dynamic>>();
        expect(
          icon.shapes.length,
          measured.length,
          reason: '${icon.name}: number of shapes',
        );
        for (var i = 0; i < measured.length; i++) {
          final expected = (measured[i]['length'] as num).toDouble();
          final actual = _measure(icon.shapes[i].path).length;
          final error = (actual - expected).abs() / math.max(expected, 1);
          if (error > worst) {
            worst = error;
            worstWhere = '${icon.name} shape $i: $actual against $expected';
          }
          expect(
            actual,
            closeTo(expected, math.max(0.05, expected * 0.005)),
            reason: '${icon.name} shape $i',
          );
        }
      }
      // ignore: avoid_print
      print(
        'Icon shapes: the largest difference in length is ${(worst * 100).toStringAsFixed(3)}% ($worstWhere).',
      );
    });

    test('every icon covers the same area of the grid', () {
      final icons = (reference['icons'] as Map).cast<String, dynamic>();
      var worst = 0.0;
      var worstWhere = '';
      for (final icon in DoxoraIcons.values) {
        final expected = ((icons[icon.name] as Map)['bounds'] as List)
            .map((n) => (n as num).toDouble())
            .toList();
        var union = Rect.zero;
        var first = true;
        for (final shape in icon.shapes) {
          final bounds = _measure(shape.path).bounds;
          union = first ? bounds : union.expandToInclude(bounds);
          first = false;
        }
        final actual = [union.left, union.top, union.right, union.bottom];
        for (var k = 0; k < 4; k++) {
          final error = (actual[k] - expected[k]).abs();
          if (error > worst) {
            worst = error;
            worstWhere = '${icon.name}: ${actual[k]} against ${expected[k]}';
          }
          expect(
            actual[k],
            closeTo(expected[k], 0.1),
            reason: '${icon.name} edge $k',
          );
        }
        // Everything stays on the 24 grid.
        expect(union.left, greaterThanOrEqualTo(0), reason: icon.name);
        expect(union.top, greaterThanOrEqualTo(0), reason: icon.name);
        expect(
          union.right,
          lessThanOrEqualTo(DoxoraIconStyle.grid),
          reason: icon.name,
        );
        expect(
          union.bottom,
          lessThanOrEqualTo(DoxoraIconStyle.grid),
          reason: icon.name,
        );
      }
      // ignore: avoid_print
      print(
        'Icon shapes: the largest difference of an edge is ${worst.toStringAsFixed(3)} grid units ($worstWhere).',
      );
    });
  });

  group('nothing is written twice', () {
    test('the icon code has no Material icon, and none of the numbers of the design', () {
      for (final path in [
        'lib/core/design/icons/doxora_icon.dart',
        'lib/core/design/icons/doxora_icon_data.dart',
      ]) {
        final code = File(path)
            .readAsLinesSync()
            .map((line) => line.replaceFirst(RegExp(r'//.*$'), ''))
            .join('\n');
        expect(code, isNot(contains('Icons.')), reason: path);
        // The numbers of the design: the grid, the stroke width, the opacity.
        final numbers = RegExp(r'(?<![\d.])(?:24|1\.75|0?\.22)(?!\d)')
            .allMatches(code)
            .map((m) => m.group(0))
            .toList();
        expect(numbers, isEmpty, reason: '$path has the numbers $numbers');
      }
    });
  });
}
