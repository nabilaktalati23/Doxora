// The calm frame (features/scanner/domain/corner_smoother.dart): easing, the
// dead zone and the jump.
import 'package:document_app/core/image/geometry.dart';
import 'package:document_app/features/scanner/domain/corner_smoother.dart';
import 'package:flutter_test/flutter_test.dart';

Quad _page(double dx, double dy) => Quad(
  (0.1 + dx, 0.1 + dy),
  (0.9 + dx, 0.1 + dy),
  (0.9 + dx, 0.9 + dy),
  (0.1 + dx, 0.9 + dy),
);

void main() {
  test('the first answer appears at once', () {
    final s = CornerSmoother();
    final q = _page(0, 0);
    expect(s.update(q), q);
    expect(s.current, q);
  });

  test('a change smaller than the dead zone leaves the frame where it is', () {
    final s = CornerSmoother(deadZone: 0.005);
    final first = s.update(_page(0, 0));
    final second = s.update(_page(0.003, -0.002));
    expect(identical(second, first), isTrue);
  });

  test('a moderate change is eased: part of the way, not all of it', () {
    final s = CornerSmoother(factor: 0.5);
    s.update(_page(0, 0));
    final moved = s.update(_page(0.05, 0));
    expect(moved.topLeft.$1, closeTo(0.1 + 0.025, 1e-9));
    expect(moved.bottomRight.$1, closeTo(0.9 + 0.025, 1e-9));
  });

  test('repeated answers converge on the page', () {
    final s = CornerSmoother(factor: 0.5);
    s.update(_page(0, 0));
    var q = s.current!;
    for (var i = 0; i < 12; i++) {
      q = s.update(_page(0.06, 0.04));
    }
    expect(q.topLeft.$1, closeTo(0.16, 0.005));
    expect(q.topLeft.$2, closeTo(0.14, 0.005));
  });

  test('a page somewhere else is taken at once, not slid to', () {
    final s = CornerSmoother(jump: 0.12);
    s.update(_page(0, 0));
    final far = _page(0.2, 0.1);
    expect(s.update(far), far);
  });

  test('forgetting makes the next answer appear at once', () {
    final s = CornerSmoother();
    s.update(_page(0, 0));
    s.reset();
    expect(s.current, isNull);
    final q = _page(0.04, 0.04);
    expect(s.update(q), q);
  });

  test('a jitter of half the dead zone never moves the frame', () {
    final s = CornerSmoother(deadZone: 0.005);
    final first = s.update(_page(0, 0));
    for (var i = 0; i < 50; i++) {
      final wobble = (i.isEven ? 1 : -1) * 0.0025;
      expect(identical(s.update(_page(wobble, -wobble)), first), isTrue);
    }
  });
}
