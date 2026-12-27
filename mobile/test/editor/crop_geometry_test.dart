// The rules of the crop frame (features/editor/domain/crop_geometry.dart): what a
// frame may be, how a drag is kept inside it, and which handle a touch takes.
import 'package:document_app/core/image/geometry.dart';
import 'package:document_app/features/editor/domain/crop_geometry.dart';
import 'package:flutter_test/flutter_test.dart';

Quad _page() => Quad((0.2, 0.2), (0.8, 0.2), (0.8, 0.8), (0.2, 0.8));

void main() {
  group('what a frame may be', () {
    test('a frame inside the photo is valid, and so is the whole photo', () {
      expect(CropGeometry.isValid(_page()), isTrue);
      expect(CropGeometry.isValid(Quad.full()), isTrue);
    });

    test('a frame that leaves the photo is not', () {
      final out = Quad((-0.1, 0.2), (0.8, 0.2), (0.8, 0.8), (0.2, 0.8));
      expect(CropGeometry.isValid(out), isFalse);
      final past = Quad((0.2, 0.2), (1.1, 0.2), (0.8, 0.8), (0.2, 0.8));
      expect(CropGeometry.isValid(past), isFalse);
    });

    test('a frame that folds or crosses itself is not', () {
      final bowtie = Quad((0.2, 0.2), (0.8, 0.8), (0.8, 0.2), (0.2, 0.8));
      expect(CropGeometry.isValid(bowtie), isFalse);
      final dent = Quad((0.2, 0.2), (0.8, 0.2), (0.5, 0.4), (0.2, 0.8));
      expect(CropGeometry.isValid(dent), isFalse);
    });

    test('a frame that is tiny, or has a very short side, is not', () {
      final tiny = Quad((0.5, 0.5), (0.55, 0.5), (0.55, 0.55), (0.5, 0.55));
      expect(CropGeometry.isValid(tiny), isFalse);
      final sliver = Quad((0.2, 0.2), (0.8, 0.2), (0.8, 0.21), (0.2, 0.21));
      expect(CropGeometry.isValid(sliver), isFalse);
    });

    test('a page seen at an angle, a trapezoid, is valid', () {
      final trapezoid = Quad((0.3, 0.1), (0.7, 0.1), (0.9, 0.9), (0.1, 0.9));
      expect(CropGeometry.isValid(trapezoid), isTrue);
    });
  });

  group('moving a corner', () {
    test('goes where the finger is when that is allowed', () {
      final moved = CropGeometry.moveCorner(_page(), 0, (0.1, 0.15));
      expect(moved.topLeft, (0.1, 0.15));
      expect(moved.topRight, _page().topRight);
    });

    test('stays inside the photo', () {
      final moved = CropGeometry.moveCorner(_page(), 0, (-0.5, -0.5));
      expect(moved.topLeft, (0.0, 0.0));
      final other = CropGeometry.moveCorner(_page(), 2, (1.7, 1.2));
      expect(other.bottomRight, (1.0, 1.0));
    });

    test('is stopped where the frame would fold, and slides to that limit', () {
      // Dragging the top left corner across the bottom right one.
      final moved = CropGeometry.moveCorner(_page(), 0, (0.9, 0.9));
      expect(CropGeometry.isValid(moved), isTrue);
      expect(moved.topLeft.$1, lessThan(0.8));
      expect(moved.topLeft.$2, lessThan(0.8));
      // It went as far as it could, not nowhere: to the line between the two
      // corners beside it, where the frame would start to fold.
      expect(moved.topLeft.$1, closeTo(0.5, 0.01));
    });

    test('does not change the other corners', () {
      final moved = CropGeometry.moveCorner(_page(), 1, (0.9, 0.1));
      expect(moved.topLeft, _page().topLeft);
      expect(moved.bottomRight, _page().bottomRight);
      expect(moved.bottomLeft, _page().bottomLeft);
    });

    test('works in a photo that is wide, and in one that is tall', () {
      for (final aspect in [1.6, 0.6]) {
        final moved = CropGeometry.moveCorner(_page(), 3, (
          0.95,
          0.05,
        ), aspect: aspect);
        expect(CropGeometry.isValid(moved, aspect: aspect), isTrue);
      }
    });
  });

  group('moving an edge', () {
    test('pushes the edge across, keeping its direction', () {
      final moved = CropGeometry.moveEdge(_page(), 0, (0.0, -0.1));
      expect(moved.topLeft.$1, closeTo(0.2, 1e-9));
      expect(moved.topLeft.$2, closeTo(0.1, 1e-9));
      expect(moved.topRight.$1, closeTo(0.8, 1e-9));
      expect(moved.topRight.$2, closeTo(0.1, 1e-9));
      expect(moved.bottomLeft, _page().bottomLeft);
    });

    test('ignores the part of the move along the edge', () {
      final moved = CropGeometry.moveEdge(_page(), 0, (0.3, -0.05));
      expect(moved.topLeft.$1, closeTo(0.2, 1e-9));
      expect(moved.topRight.$1, closeTo(0.8, 1e-9));
      expect(moved.topLeft.$2, closeTo(0.15, 1e-9));
    });

    test('is stopped at the photo and at the other edge', () {
      final up = CropGeometry.moveEdge(_page(), 0, (0.0, -0.9));
      expect(up.topLeft.$2, 0.0);
      final across = CropGeometry.moveEdge(_page(), 0, (0.0, 0.9));
      expect(CropGeometry.isValid(across), isTrue);
      expect(across.topLeft.$2, lessThan(0.8));
      expect(across.topLeft.$2, greaterThan(0.7));
    });

    test('moves the right edge sideways', () {
      final moved = CropGeometry.moveEdge(_page(), 1, (0.1, 0.0));
      expect(moved.topRight.$1, closeTo(0.9, 1e-9));
      expect(moved.bottomRight.$1, closeTo(0.9, 1e-9));
    });
  });

  group('a detection becomes a frame', () {
    test('a good one is kept', () {
      expect(
        CropGeometry.same(CropGeometry.fromDetection(_page()), _page()),
        isTrue,
      );
    });

    test('a corner a little outside the photo is pulled in', () {
      final slightly = Quad(
        (-0.02, 0.1),
        (1.03, 0.1),
        (1.0, 0.95),
        (0.0, 0.95),
      );
      final frame = CropGeometry.fromDetection(slightly);
      expect(CropGeometry.isValid(frame), isTrue);
      expect(frame.topLeft.$1, 0.0);
    });

    test('one that cannot be a page becomes the whole photo', () {
      final speck = Quad((0.5, 0.5), (0.52, 0.5), (0.52, 0.52), (0.5, 0.52));
      expect(
        CropGeometry.same(CropGeometry.fromDetection(speck), Quad.full()),
        isTrue,
      );
    });

    test('corners given in a mixed order are put in order', () {
      final mixed = Quad((0.8, 0.8), (0.2, 0.2), (0.8, 0.2), (0.2, 0.8));
      expect(
        CropGeometry.same(CropGeometry.fromDetection(mixed), _page()),
        isTrue,
      );
    });

    test('a frame turned round is not valid', () {
      final turned = Quad((0.2, 0.8), (0.8, 0.8), (0.8, 0.2), (0.2, 0.2));
      expect(CropGeometry.isValid(turned), isFalse);
    });
  });

  group('which handle a touch takes', () {
    test('the nearest corner within reach', () {
      expect(CropGeometry.nearestHandle(_page(), (0.21, 0.19), 0.05), 0);
      expect(CropGeometry.nearestHandle(_page(), (0.79, 0.81), 0.05), 2);
    });

    test('an edge when no corner is near', () {
      expect(CropGeometry.nearestHandle(_page(), (0.5, 0.21), 0.05), 4);
      expect(CropGeometry.nearestHandle(_page(), (0.79, 0.5), 0.05), 5);
      expect(CropGeometry.nearestHandle(_page(), (0.5, 0.79), 0.05), 6);
      expect(CropGeometry.nearestHandle(_page(), (0.21, 0.5), 0.05), 7);
    });

    test('a corner wins over an edge', () {
      expect(CropGeometry.nearestHandle(_page(), (0.3, 0.2), 0.2), 0);
    });

    test('nothing when the touch is far from every handle', () {
      expect(CropGeometry.nearestHandle(_page(), (0.5, 0.5), 0.05), isNull);
    });
  });

  test('two frames are the same within a tolerance', () {
    final a = _page();
    final b = Quad((0.2005, 0.2), (0.8, 0.2), (0.8, 0.8), (0.2, 0.8));
    expect(CropGeometry.same(a, b), isTrue);
    expect(CropGeometry.same(a, b, tolerance: 0.0001), isFalse);
  });

  test('dragging by handle number picks a corner or an edge', () {
    final corner = CropGeometry.drag(_page(), 0, (0.2, 0.2), (0.1, 0.1));
    expect(corner.topLeft, (0.1, 0.1));
    final edge = CropGeometry.drag(_page(), 4, (0.5, 0.2), (0.5, 0.1));
    expect(edge.topLeft.$2, closeTo(0.1, 1e-9));
  });
}
