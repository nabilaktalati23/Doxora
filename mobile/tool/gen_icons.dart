// Generates lib/core/design/icons/icons.g.dart from the approved icon set.
//
//   dart run tool/gen_icons.dart            write the generated file
//   dart run tool/gen_icons.dart --check    exit 1 if the file is out of date
//
// Needs only the Dart SDK. The sources are the design files, read as they are:
//   design-preview/assets/icons.js   the 48 icons, as SVG shapes on a 24 grid
//   design-preview/assets/doxora.css the `.ic` rules: stroke width, round
//                                    ends, the tonal fill of an active icon
//   design-preview/assets/screens.js which icons are used through `dI(...)`,
//                                    the ones that mirror in right to left
// Nothing about the icons is written twice. The generator is strict on
// purpose: an element, an attribute, a path command or a rule it does not
// know stops the run with a message, so an icon can never be drawn wrongly
// without anyone noticing.
import 'dart:io';

/// The design files, relative to the `mobile/` folder.
const String kIconsJsPath = '../design-preview/assets/icons.js';
const String kIconsCssPath = '../design-preview/assets/doxora.css';
const String kScreensJsPath = '../design-preview/assets/screens.js';

/// Where the generated file is written, relative to the `mobile/` folder.
const String kGeneratedIconsPath = 'lib/core/design/icons/icons.g.dart';

/// Thrown when a design file has something the generator does not handle.
class IconGenerationException implements Exception {
  IconGenerationException(this.message);

  final String message;

  @override
  String toString() => 'IconGenerationException: $message';
}

/// One command of SVG path data, in absolute coordinates. Only these remain
/// after reading: `M` (to), `L` (to), `C` (two controls, to), `Q` (control,
/// to), `A` (radii, rotation, to, with the two flags) and `Z`.
class PathCommand {
  const PathCommand(
    this.op,
    this.values, {
    this.large = false,
    this.sweep = false,
  });

  final String op;
  final List<double> values;
  final bool large;
  final bool sweep;

  @override
  String toString() =>
      '$op ${values.join(' ')}${op == 'A' ? ' large=$large sweep=$sweep' : ''}';
}

/// Reads SVG path data into absolute commands. Understands `M L H V C S Q T A
/// Z` and their relative forms, numbers written without separators (`1.5-2`,
/// `.4.4`) and arc flags written without separators.
List<PathCommand> parsePathData(String data) {
  final scanner = _PathScanner(data);
  final commands = <PathCommand>[];
  var x = 0.0, y = 0.0; // the current point
  var startX = 0.0, startY = 0.0; // the start of the current subpath
  double? lastCubicX, lastCubicY; // the second control of the last C or S
  double? lastQuadX, lastQuadY; // the control of the last Q or T
  String? command;
  var first = true;

  while (true) {
    scanner.skipSeparators();
    if (scanner.atEnd) break;
    if (scanner.atCommand) {
      command = scanner.readCommand();
      if (first && command != 'M' && command != 'm') {
        throw IconGenerationException(
          'Path data must start with a move: "$data".',
        );
      }
      first = false;
      if (command == 'Z' || command == 'z') {
        commands.add(const PathCommand('Z', []));
        x = startX;
        y = startY;
        lastCubicX = lastCubicY = lastQuadX = lastQuadY = null;
        continue;
      }
    } else if (command == null || command == 'Z' || command == 'z') {
      throw IconGenerationException('Unexpected number in path data: "$data".');
    }

    final relative = command == command.toLowerCase();
    final upper = command.toUpperCase();
    double ox = relative ? x : 0, oy = relative ? y : 0;
    switch (upper) {
      case 'M':
        final nx = ox + scanner.number(), ny = oy + scanner.number();
        commands.add(PathCommand('M', [nx, ny]));
        x = startX = nx;
        y = startY = ny;
        lastCubicX = lastCubicY = lastQuadX = lastQuadY = null;
        // More pairs after a move are lines.
        command = relative ? 'l' : 'L';
      case 'L':
        final nx = ox + scanner.number(), ny = oy + scanner.number();
        commands.add(PathCommand('L', [nx, ny]));
        x = nx;
        y = ny;
        lastCubicX = lastCubicY = lastQuadX = lastQuadY = null;
      case 'H':
        final nx = ox + scanner.number();
        commands.add(PathCommand('L', [nx, y]));
        x = nx;
        lastCubicX = lastCubicY = lastQuadX = lastQuadY = null;
      case 'V':
        final ny = oy + scanner.number();
        commands.add(PathCommand('L', [x, ny]));
        y = ny;
        lastCubicX = lastCubicY = lastQuadX = lastQuadY = null;
      case 'C':
        final x1 = ox + scanner.number(), y1 = oy + scanner.number();
        final x2 = ox + scanner.number(), y2 = oy + scanner.number();
        final nx = ox + scanner.number(), ny = oy + scanner.number();
        commands.add(PathCommand('C', [x1, y1, x2, y2, nx, ny]));
        lastCubicX = x2;
        lastCubicY = y2;
        lastQuadX = lastQuadY = null;
        x = nx;
        y = ny;
      case 'S':
        // The first control mirrors the last second control about the point.
        final x1 = lastCubicX == null ? x : 2 * x - lastCubicX;
        final y1 = lastCubicY == null ? y : 2 * y - lastCubicY;
        final x2 = ox + scanner.number(), y2 = oy + scanner.number();
        final nx = ox + scanner.number(), ny = oy + scanner.number();
        commands.add(PathCommand('C', [x1, y1, x2, y2, nx, ny]));
        lastCubicX = x2;
        lastCubicY = y2;
        lastQuadX = lastQuadY = null;
        x = nx;
        y = ny;
      case 'Q':
        final x1 = ox + scanner.number(), y1 = oy + scanner.number();
        final nx = ox + scanner.number(), ny = oy + scanner.number();
        commands.add(PathCommand('Q', [x1, y1, nx, ny]));
        lastQuadX = x1;
        lastQuadY = y1;
        lastCubicX = lastCubicY = null;
        x = nx;
        y = ny;
      case 'T':
        final x1 = lastQuadX == null ? x : 2 * x - lastQuadX;
        final y1 = lastQuadY == null ? y : 2 * y - lastQuadY;
        final nx = ox + scanner.number(), ny = oy + scanner.number();
        commands.add(PathCommand('Q', [x1, y1, nx, ny]));
        lastQuadX = x1;
        lastQuadY = y1;
        lastCubicX = lastCubicY = null;
        x = nx;
        y = ny;
      case 'A':
        final rx = scanner.number().abs(), ry = scanner.number().abs();
        final rotation = scanner.number();
        final large = scanner.flag(), sweep = scanner.flag();
        final nx = ox + scanner.number(), ny = oy + scanner.number();
        if (nx == x && ny == y) {
          // An arc to the point it starts at draws nothing.
        } else if (rx == 0 || ry == 0) {
          commands.add(PathCommand('L', [nx, ny]));
        } else {
          commands.add(
            PathCommand(
              'A',
              [rx, ry, rotation, nx, ny],
              large: large,
              sweep: sweep,
            ),
          );
        }
        lastCubicX = lastCubicY = lastQuadX = lastQuadY = null;
        x = nx;
        y = ny;
      default:
        throw IconGenerationException(
          'Path command "$command" is not supported.',
        );
    }
  }
  if (commands.isEmpty) throw IconGenerationException('Empty path data.');
  return commands;
}

class _PathScanner {
  _PathScanner(this._text);

  final String _text;
  int _at = 0;

  static final RegExp _numberPattern = RegExp(
    r'[-+]?(?:\d+\.?\d*|\.\d+)(?:[eE][-+]?\d+)?',
  );

  bool get atEnd => _at >= _text.length;

  bool get atCommand => RegExp(r'[A-Za-z]').hasMatch(_text[_at]);

  String readCommand() => _text[_at++];

  void skipSeparators() {
    while (_at < _text.length &&
        (_text[_at] == ' ' ||
            _text[_at] == ',' ||
            _text[_at] == '\n' ||
            _text[_at] == '\t')) {
      _at++;
    }
  }

  double number() {
    skipSeparators();
    final match = _numberPattern.matchAsPrefix(_text, _at);
    if (match == null) {
      throw IconGenerationException('Expected a number at $_at in "$_text".');
    }
    _at = match.end;
    return double.parse(match.group(0)!);
  }

  bool flag() {
    skipSeparators();
    if (_at >= _text.length || (_text[_at] != '0' && _text[_at] != '1')) {
      throw IconGenerationException(
        'Expected an arc flag (0 or 1) at $_at in "$_text".',
      );
    }
    return _text[_at++] == '1';
  }
}

/// How one drawable element of an icon is painted, after the style of the icon
/// set, the attributes of its groups and its own attributes are applied.
class _Style {
  const _Style({
    this.fill = 'none',
    this.stroke = true,
    this.strokeWidth,
    this.flatEnds = false,
    this.dash,
  });

  /// `none`, `solid` or `tonal`.
  final String fill;
  final bool stroke;
  final double? strokeWidth;
  final bool flatEnds;
  final (double, double)? dash;

  _Style copyWith({
    String? fill,
    bool? stroke,
    double? strokeWidth,
    bool? flatEnds,
    (double, double)? dash,
  }) => _Style(
    fill: fill ?? this.fill,
    stroke: stroke ?? this.stroke,
    strokeWidth: strokeWidth ?? this.strokeWidth,
    flatEnds: flatEnds ?? this.flatEnds,
    dash: dash ?? this.dash,
  );
}

class _Shape {
  const _Shape(this.commands, this.style);

  final List<PathCommand> commands;
  final _Style style;
}

const Set<String> _styleAttributes = {
  'fill',
  'stroke',
  'stroke-width',
  'stroke-dasharray',
  'stroke-linecap',
  'class',
};

const Map<String, Set<String>> _elementAttributes = {
  'path': {'d', ..._styleAttributes},
  'circle': {'cx', 'cy', 'r', ..._styleAttributes},
  'rect': {'x', 'y', 'width', 'height', 'rx', ..._styleAttributes},
  'g': _styleAttributes,
};

final RegExp _tagPattern = RegExp(
  r'<(/?)([a-zA-Z]+)((?:\s+[a-zA-Z-]+="[^"]*")*)\s*(/?)>',
);
final RegExp _attributePattern = RegExp(r'([a-zA-Z-]+)="([^"]*)"');

double _attributeNumber(
  Map<String, String> attributes,
  String name,
  String icon,
) {
  final text = attributes[name];
  final value = text == null ? null : double.tryParse(text);
  if (value == null) {
    throw IconGenerationException(
      '$icon: "$name" must be a number, not "$text".',
    );
  }
  return value;
}

_Style _applyAttributes(
  _Style base,
  Map<String, String> attributes,
  String icon,
) {
  var style = base;
  final cssClass = attributes['class'];
  if (cssClass != null && cssClass != 'f') {
    throw IconGenerationException(
      '$icon: class "$cssClass" is not known (only "f").',
    );
  }
  final fill = attributes['fill'];
  if (fill != null) {
    if (cssClass != null) {
      throw IconGenerationException(
        '$icon: a shape cannot have both class "f" and a fill.',
      );
    }
    if (fill == 'currentColor') {
      style = style.copyWith(fill: 'solid');
    } else if (fill == 'none') {
      style = style.copyWith(fill: 'none');
    } else {
      throw IconGenerationException(
        '$icon: fill "$fill" is not known (currentColor or none).',
      );
    }
  }
  if (cssClass == 'f') style = style.copyWith(fill: 'tonal');
  final stroke = attributes['stroke'];
  if (stroke != null) {
    if (stroke == 'none') {
      style = style.copyWith(stroke: false);
    } else if (stroke == 'currentColor') {
      style = style.copyWith(stroke: true);
    } else {
      throw IconGenerationException(
        '$icon: stroke "$stroke" is not known (currentColor or none).',
      );
    }
  }
  if (attributes.containsKey('stroke-width')) {
    style = style.copyWith(
      strokeWidth: _attributeNumber(attributes, 'stroke-width', icon),
    );
  }
  final cap = attributes['stroke-linecap'];
  if (cap != null) {
    if (cap == 'butt') {
      style = style.copyWith(flatEnds: true);
    } else if (cap != 'round') {
      throw IconGenerationException(
        '$icon: stroke-linecap "$cap" is not known (butt or round).',
      );
    }
  }
  final dash = attributes['stroke-dasharray'];
  if (dash != null) {
    final parts = dash
        .trim()
        .split(RegExp(r'[\s,]+'))
        .map(double.tryParse)
        .toList();
    if (parts.length != 2 || parts.any((p) => p == null || p <= 0)) {
      throw IconGenerationException(
        '$icon: stroke-dasharray "$dash" must be two positive numbers.',
      );
    }
    style = style.copyWith(dash: (parts[0]!, parts[1]!));
  }
  return style;
}

String _g(double v) => v.toString();

List<PathCommand> _circle(double cx, double cy, double r) => [
  PathCommand('M', [cx + r, cy]),
  PathCommand('A', [r, r, 0, cx - r, cy], sweep: true),
  PathCommand('A', [r, r, 0, cx + r, cy], sweep: true),
  const PathCommand('Z', []),
];

List<PathCommand> _rect(double x, double y, double w, double h, double rx) {
  if (rx == 0) {
    return parsePathData(
      'M${_g(x)} ${_g(y)}H${_g(x + w)}V${_g(y + h)}H${_g(x)}Z',
    );
  }
  return parsePathData(
    'M${_g(x + rx)} ${_g(y)}H${_g(x + w - rx)}A${_g(rx)} ${_g(rx)} 0 0 1 ${_g(x + w)} ${_g(y + rx)}'
    'V${_g(y + h - rx)}A${_g(rx)} ${_g(rx)} 0 0 1 ${_g(x + w - rx)} ${_g(y + h)}'
    'H${_g(x + rx)}A${_g(rx)} ${_g(rx)} 0 0 1 ${_g(x)} ${_g(y + h - rx)}'
    'V${_g(y + rx)}A${_g(rx)} ${_g(rx)} 0 0 1 ${_g(x + rx)} ${_g(y)}Z',
  );
}

/// The drawable shapes of one icon's SVG markup, in painting order.
List<_Shape> _readMarkup(String markup, String icon) {
  final shapes = <_Shape>[];
  final styles = <_Style>[
    const _Style(),
  ]; // the style of the icon set, then each open group
  var at = 0;
  for (final match in _tagPattern.allMatches(markup)) {
    if (markup.substring(at, match.start).trim().isNotEmpty) {
      throw IconGenerationException(
        '$icon: unexpected text "${markup.substring(at, match.start)}".',
      );
    }
    at = match.end;
    final closing = match.group(1) == '/';
    final name = match.group(2)!;
    final selfClosing = match.group(4) == '/';
    if (!_elementAttributes.containsKey(name)) {
      throw IconGenerationException('$icon: element <$name> is not supported.');
    }
    if (closing) {
      if (name != 'g' || styles.length == 1) {
        throw IconGenerationException('$icon: unbalanced </$name>.');
      }
      styles.removeLast();
      continue;
    }
    final attributes = {
      for (final m in _attributePattern.allMatches(match.group(3)!))
        m.group(1)!: m.group(2)!,
    };
    for (final attribute in attributes.keys) {
      if (!_elementAttributes[name]!.contains(attribute)) {
        throw IconGenerationException(
          '$icon: <$name> attribute "$attribute" is not supported.',
        );
      }
    }
    final style = _applyAttributes(styles.last, attributes, icon);
    if (name == 'g') {
      if (selfClosing) throw IconGenerationException('$icon: an empty <g>.');
      styles.add(style);
      continue;
    }
    final List<PathCommand> commands;
    switch (name) {
      case 'path':
        commands = parsePathData(
          attributes['d'] ??
              (throw IconGenerationException('$icon: a path without "d".')),
        );
      case 'circle':
        commands = _circle(
          _attributeNumber(attributes, 'cx', icon),
          _attributeNumber(attributes, 'cy', icon),
          _attributeNumber(attributes, 'r', icon),
        );
      default:
        commands = _rect(
          _attributeNumber(attributes, 'x', icon),
          _attributeNumber(attributes, 'y', icon),
          _attributeNumber(attributes, 'width', icon),
          _attributeNumber(attributes, 'height', icon),
          attributes.containsKey('rx')
              ? _attributeNumber(attributes, 'rx', icon)
              : 0,
        );
    }
    shapes.add(_Shape(commands, style));
  }
  if (markup.substring(at).trim().isNotEmpty) {
    throw IconGenerationException(
      '$icon: unexpected text "${markup.substring(at)}".',
    );
  }
  if (styles.length != 1) {
    throw IconGenerationException('$icon: a <g> is not closed.');
  }
  if (shapes.isEmpty) throw IconGenerationException('$icon: no shapes.');
  return shapes;
}

/// A number as Dart source: at most four decimals, always with a point.
String _n(double value) {
  var text = (value.abs() < 0.00005 ? 0.0 : value).toStringAsFixed(4);
  text = text.replaceFirst(RegExp(r'0+$'), '');
  if (text.endsWith('.')) text += '0';
  return text;
}

String _pathSource(List<PathCommand> commands) {
  final lines = <String>[];
  for (final c in commands) {
    final v = c.values;
    switch (c.op) {
      case 'M':
        lines.add('..moveTo(${_n(v[0])}, ${_n(v[1])})');
      case 'L':
        lines.add('..lineTo(${_n(v[0])}, ${_n(v[1])})');
      case 'C':
        lines.add('..cubicTo(${v.map(_n).join(', ')})');
      case 'Q':
        lines.add('..quadraticBezierTo(${v.map(_n).join(', ')})');
      case 'A':
        lines.add(
          '..arcToPoint(Offset(${_n(v[3])}, ${_n(v[4])}), radius: Radius.elliptical(${_n(v[0])}, ${_n(v[1])}), '
          'rotation: ${_n(v[2])}, largeArc: ${c.large}, clockwise: ${c.sweep})',
        );
      case 'Z':
        lines.add('..close()');
    }
  }
  return 'Path()\n          ${lines.join('\n          ')}';
}

String _shapeSource(_Shape shape) {
  final style = shape.style;
  final named = <String>[
    if (style.fill != 'none') 'fill: DoxoraIconFill.${style.fill}',
    if (!style.stroke) 'stroke: false',
    if (style.strokeWidth != null) 'strokeWidth: ${_n(style.strokeWidth!)}',
    if (style.flatEnds) 'flatEnds: true',
    if (style.dash != null)
      'dash: (${_n(style.dash!.$1)}, ${_n(style.dash!.$2)})',
  ];
  return 'DoxoraIconShape(\n        ${_pathSource(shape.commands)},${named.isEmpty ? '' : '\n        ${named.join(', ')},'}\n      )';
}

/// The icons of `icons.js`, in file order, with their SVG markup.
List<MapEntry<String, String>> readIcons(String iconsJs) {
  final start = iconsJs.indexOf('const ICONS = {');
  if (start < 0) {
    throw IconGenerationException('icons.js has no "const ICONS = {".');
  }
  final end = iconsJs.indexOf('\n};', start);
  if (end < 0) {
    throw IconGenerationException('icons.js: the ICONS object is not closed.');
  }
  final entry = RegExp(r"^  (\w+): '(.*)',?$");
  final icons = <MapEntry<String, String>>[];
  for (final line in iconsJs.substring(start, end).split('\n').skip(1)) {
    if (line.trim().isEmpty) continue;
    final match = entry.firstMatch(line.trimRight());
    if (match == null) {
      throw IconGenerationException('icons.js: cannot read the line "$line".');
    }
    if (icons.any((e) => e.key == match.group(1))) {
      throw IconGenerationException(
        'icons.js: "${match.group(1)}" is defined twice.',
      );
    }
    icons.add(MapEntry(match.group(1)!, match.group(2)!));
  }
  if (icons.isEmpty) throw IconGenerationException('icons.js: no icons found.');
  return icons;
}

/// The values of one CSS rule: `selector { a: b; c: d; }`.
Map<String, String> _cssRule(String css, String selector) {
  final match = RegExp(
    '^${RegExp.escape(selector)}\\s*\\{([^}]*)\\}',
    multiLine: true,
  ).firstMatch(css);
  if (match == null) {
    throw IconGenerationException('doxora.css has no rule "$selector".');
  }
  return {
    for (final declaration in match.group(1)!.split(';'))
      if (declaration.contains(':'))
        declaration.split(':').first.trim(): declaration
            .substring(declaration.indexOf(':') + 1)
            .trim(),
  };
}

/// Returns the full text of `icons.g.dart` for the content of the design files.
String generateIcons({
  required String iconsJs,
  required String css,
  required String screensJs,
}) {
  // The style of the icon set: one value, one place (doxora.css).
  final base = _cssRule(css, '.ic');
  if (base['fill'] != 'none' || base['stroke'] != 'currentColor') {
    throw IconGenerationException(
      '.ic must be fill: none and stroke: currentColor.',
    );
  }
  if (base['stroke-linecap'] != 'round' || base['stroke-linejoin'] != 'round') {
    throw IconGenerationException(
      '.ic must have round caps and joins; the painter draws them so.',
    );
  }
  final strokeWidth = double.tryParse(base['stroke-width'] ?? '');
  if (strokeWidth == null) {
    throw IconGenerationException('.ic has no stroke-width.');
  }
  if (_cssRule(css, '.ic .f')['fill'] != 'transparent') {
    throw IconGenerationException('.ic .f must be fill: transparent.');
  }
  final active = _cssRule(css, '.ic.on .f');
  final tonalOpacity = double.tryParse(active['fill-opacity'] ?? '');
  if (active['fill'] != 'currentColor' || tonalOpacity == null) {
    throw IconGenerationException(
      '.ic.on .f must be fill: currentColor with a fill-opacity.',
    );
  }
  if (_cssRule(css, '[dir=rtl] .ic.dir')['transform'] != 'scaleX(-1)') {
    throw IconGenerationException(
      '[dir=rtl] .ic.dir must mirror with scaleX(-1).',
    );
  }

  // The grid, written in the header of icons.js and in the viewBox of its helper.
  final header = RegExp(r'(\d+)px grid, ([\d.]+) stroke').firstMatch(iconsJs);
  final viewBox = RegExp(r'viewBox="0 0 (\d+) (\d+)"').firstMatch(iconsJs);
  if (header == null || viewBox == null) {
    throw IconGenerationException(
      'icons.js: cannot find the grid in its header or its viewBox.',
    );
  }
  final grid = int.parse(header.group(1)!);
  if (int.parse(viewBox.group(1)!) != grid ||
      int.parse(viewBox.group(2)!) != grid) {
    throw IconGenerationException(
      'icons.js: the header says a $grid grid but the viewBox differs.',
    );
  }
  if (double.parse(header.group(2)!) != strokeWidth) {
    throw IconGenerationException(
      'icons.js says stroke ${header.group(2)} but doxora.css says $strokeWidth.',
    );
  }

  final icons = readIcons(iconsJs);
  final names = icons.map((e) => e.key).toSet();
  final mirrored = {
    for (final m in RegExp(r"\bdI\('(\w+)'").allMatches(screensJs)) m.group(1)!,
  };
  for (final name in mirrored) {
    if (!names.contains(name)) {
      throw IconGenerationException(
        'screens.js mirrors "$name", which icons.js does not define.',
      );
    }
  }

  final out = StringBuffer()
    ..writeln('// GENERATED CODE - DO NOT EDIT.')
    ..writeln('//')
    ..writeln(
      '// Sources: design-preview/assets/icons.js (the icons), doxora.css (the `.ic` rules)',
    )
    ..writeln('// and screens.js (which icons mirror in right to left).')
    ..writeln(
      '// Generator: tool/gen_icons.dart. To regenerate, run this from mobile/:',
    )
    ..writeln('//   dart run tool/gen_icons.dart')
    ..writeln('//')
    ..writeln(
      '// The formatter leaves this file alone so the output stays byte for byte the same.',
    )
    ..writeln('// dart format off')
    ..writeln('// ignore_for_file: type=lint')
    ..writeln()
    ..writeln("import 'dart:ui' show Offset, Path, Radius;")
    ..writeln()
    ..writeln(
      "import 'package:document_app/core/design/icons/doxora_icon_data.dart';",
    )
    ..writeln()
    ..writeln('/// The style of the icon set, as written in the design files.')
    ..writeln('abstract final class DoxoraIconStyle {')
    ..writeln('  /// The side of the square the icons are drawn on.')
    ..writeln('  static const double grid = ${_n(grid.toDouble())};')
    ..writeln()
    ..writeln(
      '  /// The stroke width, in grid units. Ends and joins are round.',
    )
    ..writeln('  static const double strokeWidth = ${_n(strokeWidth)};')
    ..writeln()
    ..writeln('  /// The opacity of the tonal fill of an active icon.')
    ..writeln('  static const double tonalOpacity = ${_n(tonalOpacity)};')
    ..writeln('}')
    ..writeln()
    ..writeln(
      '/// The ${icons.length} icons of the Doxora set, by their names in the design files.',
    )
    ..writeln('abstract final class DoxoraIcons {');
  for (final icon in icons) {
    final shapes = _readMarkup(icon.value, icon.key);
    out
      ..writeln('  static final DoxoraIconData ${icon.key} = DoxoraIconData(')
      ..writeln("    '${icon.key}',")
      ..writeln('    () => [')
      ..writeln(shapes.map((s) => '      ${_shapeSource(s)},').join('\n'))
      ..writeln('    ],')
      ..writeln(
        mirrored.contains(icon.key) ? '    mirrorsInRtl: true,' : '    ',
      )
      ..writeln('  );')
      ..writeln();
  }
  out
    ..writeln('  /// Every icon, in the order of the design file.')
    ..writeln('  static final List<DoxoraIconData> values = <DoxoraIconData>[')
    ..writeln(icons.map((e) => '    ${e.key},').join('\n'))
    ..writeln('  ];')
    ..writeln('}');
  return out.toString().replaceAll(RegExp(r'\n    \n'), '\n');
}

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
  final sources = {
    for (final path in [kIconsJsPath, kIconsCssPath, kScreensJsPath])
      path: File('$mobile/$path'),
  };
  for (final entry in sources.entries) {
    if (!entry.value.existsSync()) {
      stderr.writeln('Design file not found: ${entry.value.path}');
      exitCode = 66;
      return;
    }
  }
  String read(String path) => sources[path]!
      .readAsStringSync()
      .replaceAll('\r\n', '\n')
      .replaceFirst('﻿', '');

  final String text;
  try {
    text = generateIcons(
      iconsJs: read(kIconsJsPath),
      css: read(kIconsCssPath),
      screensJs: read(kScreensJsPath),
    );
  } on IconGenerationException catch (e) {
    stderr.writeln(e);
    exitCode = 1;
    return;
  }

  final outFile = File('$mobile/$kGeneratedIconsPath');
  if (check) {
    final current = outFile.existsSync()
        ? outFile.readAsStringSync().replaceAll('\r\n', '\n')
        : '';
    if (current == text) {
      stdout.writeln('$kGeneratedIconsPath is up to date.');
    } else {
      stderr.writeln(
        '$kGeneratedIconsPath is out of date. Run: dart run tool/gen_icons.dart',
      );
      exitCode = 1;
    }
    return;
  }
  outFile.parent.createSync(recursive: true);
  outFile.writeAsStringSync(text);
  stdout.writeln(
    'Wrote $kGeneratedIconsPath (${text.split('\n').length - 1} lines).',
  );
}
