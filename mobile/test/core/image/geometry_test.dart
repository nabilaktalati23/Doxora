// The corners of a page: ordering, validity, turning (core/image/geometry.dart).
import 'package:document_app/core/image/geometry.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('orderCorners', () {
    test('puts four points in order from the top left, clockwise', () {
      final shuffled = <Pt>[(0.9, 0.9), (0.1, 0.1), (0.1, 0.9), (0.9, 0.1)];
      expect(orderCorners(shuffled), [
        (0.1, 0.1),
        (0.9, 0.1),
        (0.9, 0.9),
        (0.1, 0.9),
      ]);
    });

    test('works for a page turned by 40 degrees', () {
      // A rectangle turned a lot: the sums and differences still sort it.
      final turned = <Pt>[(0.5, 0.05), (0.95, 0.5), (0.5, 0.95), (0.05, 0.5)];
      final ordered = orderCorners([
        turned[2],
        turned[0],
        turned[3],
        turned[1],
      ]);
      expect(ordered.toSet(), turned.toSet());
      expect(isConvexQuad(ordered), isTrue);
    });

    test('refuses anything but four points', () {
      expect(() => orderCorners([(0, 0), (1, 1)]), throwsArgumentError);
    });
  });

  group('Quad', () {
    test('full covers the whole picture', () {
      final q = Quad.full();
      expect(q.area, closeTo(1, 1e-12));
      expect(q.isUsable, isTrue);
      expect(q.toList(), [0, 0, 1, 0, 1, 1, 0, 1]);
    });

    test('round-trips through eight numbers', () {
      final eight = [0.1, 0.12, 0.9, 0.1, 0.88, 0.95, 0.08, 0.9];
      expect(Quad.fromList(eight).toList(), eight);
    });

    test('refuses what is not four corners or not finite numbers', () {
      expect(() => Quad.fromList([0, 0, 1]), throwsArgumentError);
      expect(
        () => Quad((0, 0), (double.nan, 0), (1, 1), (0, 1)),
        throwsArgumentError,
      );
      expect(
        () => Quad((0, 0), (1, 0), (double.infinity, 1), (0, 1)),
        throwsArgumentError,
      );
    });

    test('a crossed quad is not usable', () {
      // Top corners swapped: the sides cross.
      final crossed = Quad((1, 0), (0, 0), (1, 1), (0, 1));
      expect(crossed.isConvex, isFalse);
      expect(crossed.isUsable, isFalse);
    });

    test('a tiny quad is not usable', () {
      final tiny = Quad((0.4, 0.4), (0.45, 0.4), (0.45, 0.45), (0.4, 0.45));
      expect(tiny.isUsable, isFalse);
    });

    test('a quad far outside the picture is not usable', () {
      final out = Quad((-0.5, -0.5), (0.5, -0.5), (0.5, 0.5), (-0.5, 0.5));
      expect(out.isUsable, isFalse);
    });

    test('three points on a line are not usable', () {
      final line = Quad((0, 0), (0.5, 0), (1, 0), (0.5, 1));
      expect(line.isUsable, isFalse);
    });

    test('a slight overshoot of the frame is allowed', () {
      final q = Quad(
        (-0.02, -0.02),
        (1.02, -0.02),
        (1.02, 1.02),
        (-0.02, 1.02),
      );
      expect(q.isUsable, isTrue);
    });

    test('converts to pixels', () {
      final px = Quad(
        (0.1, 0.2),
        (0.9, 0.2),
        (0.9, 0.8),
        (0.1, 0.8),
      ).inPixels(100, 200);
      expect(px[0], (10.0, 40.0));
      expect(px[2], (90.0, 160.0));
    });

    test('is a value', () {
      expect(Quad.full(), Quad.full());
      expect(Quad.full().hashCode, Quad.full().hashCode);
      expect(Quad.full(), isNot(Quad((0, 0), (1, 0), (1, 1), (0.1, 1))));
    });
  });

  group('rotated', () {
    final q = Quad((0.1, 0.1), (0.9, 0.2), (0.8, 0.9), (0.2, 0.8));

    test('zero turns and four turns change nothing', () {
      expect(q.rotated(0), q);
      expect(q.rotated(4), q);
    });

    test('one turn moves the bottom left corner to the top left', () {
      final r = q.rotated(1);
      expect(r.topLeft, q.bottomLeft);
      expect(r.topRight, q.topLeft);
      expect(r.bottomRight, q.topRight);
      expect(r.bottomLeft, q.bottomRight);
    });

    test('four single turns come back to the start', () {
      expect(q.rotated(1).rotated(1).rotated(1).rotated(1), q);
      expect(q.rotated(2).rotated(2), q);
    });

    test('three turns equal one turn the other way', () {
      final r = q.rotated(3);
      expect(r.topLeft, q.topRight);
    });
  });

  test('polygonArea of a unit square is one, whichever way it runs', () {
    expect(polygonArea([(0, 0), (1, 0), (1, 1), (0, 1)]), 1);
    expect(polygonArea([(0, 1), (1, 1), (1, 0), (0, 0)]), 1);
  });
}
