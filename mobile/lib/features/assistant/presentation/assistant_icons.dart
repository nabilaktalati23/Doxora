import 'dart:ui' show Offset, Path, Radius, RRect;

import 'package:document_app/core/design/icons/doxora_icon_data.dart';

/// The few icons the assistant needs that the Doxora set does not have, drawn on
/// the same grid (24), with the same round 1.75 stroke and no fills, so that they
/// sit next to `DoxoraIcons` without a visible seam. Draw them with `DoxoraIcon`.
abstract final class AssistantIcons {
  /// An AI spark: a large four-pointed star with two small ones.
  static final DoxoraIconData sparkles = DoxoraIconData('sparkles', () {
    final big = Path();
    _sparkle(big, 10.2, 13.6, 7.2);
    final small = Path();
    _sparkle(small, 18.6, 5.8, 3.0);
    final tiny = Path();
    _sparkle(tiny, 19.4, 18.4, 2.0);
    return [
      DoxoraIconShape(big),
      DoxoraIconShape(small),
      DoxoraIconShape(tiny),
    ];
  });

  /// A paper plane: send. It points along the reading direction, so it turns
  /// around in right-to-left text.
  static final DoxoraIconData send = DoxoraIconData('send', () {
    return [
      DoxoraIconShape(
        Path()
          ..moveTo(21.2, 2.8)
          ..lineTo(14.6, 21.0)
          ..lineTo(10.8, 13.2)
          ..lineTo(3.0, 9.4)
          ..close(),
      ),
      DoxoraIconShape(
        Path()
          ..moveTo(21.2, 2.8)
          ..lineTo(10.8, 13.2),
      ),
    ];
  }, mirrorsInRtl: true);

  /// A circular arrow: try again.
  static final DoxoraIconData refresh = DoxoraIconData('refresh', () {
    return [
      DoxoraIconShape(
        Path()
          ..moveTo(20.5, 12.0)
          ..arcToPoint(
            const Offset(12.0, 3.5),
            radius: const Radius.circular(8.5),
            largeArc: true,
            clockwise: true,
          )
          ..cubicTo(14.4, 3.5, 16.7, 4.5, 18.4, 6.1)
          ..lineTo(20.5, 8.2),
      ),
      DoxoraIconShape(
        Path()
          ..moveTo(20.5, 3.4)
          ..lineTo(20.5, 8.2)
          ..lineTo(15.7, 8.2),
      ),
    ];
  });

  /// A cloud with a slash: no connection.
  static final DoxoraIconData cloudOff = DoxoraIconData('cloudOff', () {
    return [
      DoxoraIconShape(
        Path()
          ..moveTo(3.0, 3.0)
          ..lineTo(21.0, 21.0),
      ),
      DoxoraIconShape(
        Path()
          ..moveTo(6.0, 6.6)
          ..arcToPoint(
            const Offset(8.6, 18.6),
            radius: const Radius.circular(6.6),
            clockwise: false,
          )
          ..lineTo(16.8, 18.6)
          ..arcToPoint(
            const Offset(18.2, 18.4),
            radius: const Radius.circular(4.2),
            clockwise: false,
          ),
      ),
      DoxoraIconShape(
        Path()
          ..moveTo(20.8, 16.0)
          ..arcToPoint(
            const Offset(17.0, 10.0),
            radius: const Radius.circular(4.2),
            clockwise: false,
          )
          ..lineTo(15.4, 10.0)
          ..arcToPoint(
            const Offset(10.2, 5.6),
            radius: const Radius.circular(6.6),
            clockwise: false,
          ),
      ),
    ];
  });

  /// Two stacked units with their lights: the server.
  static final DoxoraIconData server = DoxoraIconData('server', () {
    return [
      DoxoraIconShape(
        Path()..addRRect(
          RRect.fromLTRBR(3.0, 3.5, 21.0, 10.5, const Radius.circular(2.4)),
        ),
      ),
      DoxoraIconShape(
        Path()..addRRect(
          RRect.fromLTRBR(3.0, 13.5, 21.0, 20.5, const Radius.circular(2.4)),
        ),
      ),
      DoxoraIconShape(
        Path()
          ..moveTo(7.2, 7.0)
          ..lineTo(7.21, 7.0)
          ..moveTo(7.2, 17.0)
          ..lineTo(7.21, 17.0),
        strokeWidth: 2.4,
      ),
    ];
  });

  /// A page with an arrow going up: choose a document to send.
  static final DoxoraIconData uploadDoc = DoxoraIconData('uploadDoc', () {
    return [
      DoxoraIconShape(
        Path()
          ..moveTo(6.0, 5.0)
          ..arcToPoint(
            const Offset(7.5, 3.5),
            radius: const Radius.circular(1.5),
            clockwise: true,
          )
          ..lineTo(13.5, 3.5)
          ..lineTo(19.0, 9.0)
          ..lineTo(19.0, 19.0)
          ..arcToPoint(
            const Offset(17.5, 20.5),
            radius: const Radius.circular(1.5),
            clockwise: true,
          )
          ..lineTo(7.5, 20.5)
          ..arcToPoint(
            const Offset(6.0, 19.0),
            radius: const Radius.circular(1.5),
            clockwise: true,
          )
          ..close(),
      ),
      DoxoraIconShape(
        Path()
          ..moveTo(13.5, 3.5)
          ..lineTo(13.5, 9.0)
          ..lineTo(19.0, 9.0),
      ),
      DoxoraIconShape(
        Path()
          ..moveTo(12.5, 17.2)
          ..lineTo(12.5, 12.0)
          ..moveTo(10.0, 14.3)
          ..lineTo(12.5, 11.8)
          ..lineTo(15.0, 14.3),
      ),
    ];
  });

  /// A speech bubble: the chat.
  static final DoxoraIconData chat = DoxoraIconData('chat', () {
    return [
      DoxoraIconShape(
        Path()
          ..moveTo(20.5, 14.5)
          ..arcToPoint(
            const Offset(18.5, 16.5),
            radius: const Radius.circular(2.0),
            clockwise: true,
          )
          ..lineTo(7.5, 16.5)
          ..lineTo(3.5, 20.5)
          ..lineTo(3.5, 5.5)
          ..arcToPoint(
            const Offset(5.5, 3.5),
            radius: const Radius.circular(2.0),
            clockwise: true,
          )
          ..lineTo(18.5, 3.5)
          ..arcToPoint(
            const Offset(20.5, 5.5),
            radius: const Radius.circular(2.0),
            clockwise: true,
          )
          ..close(),
      ),
    ];
  });

  /// A clock: waiting.
  static final DoxoraIconData clock = DoxoraIconData('clock', () {
    return [
      DoxoraIconShape(
        Path()
          ..moveTo(20.5, 12.0)
          ..arcToPoint(
            const Offset(3.5, 12.0),
            radius: const Radius.circular(8.5),
            clockwise: true,
          )
          ..arcToPoint(
            const Offset(20.5, 12.0),
            radius: const Radius.circular(8.5),
            clockwise: true,
          )
          ..close(),
      ),
      DoxoraIconShape(
        Path()
          ..moveTo(12.0, 7.4)
          ..lineTo(12.0, 12.0)
          ..lineTo(15.2, 13.9),
      ),
    ];
  });

  /// A four-pointed star, drawn with its points joined by curves that meet at the
  /// middle (a spark).
  static void _sparkle(Path path, double cx, double cy, double r) {
    path
      ..moveTo(cx, cy - r)
      ..quadraticBezierTo(cx, cy, cx + r, cy)
      ..quadraticBezierTo(cx, cy, cx, cy + r)
      ..quadraticBezierTo(cx, cy, cx - r, cy)
      ..quadraticBezierTo(cx, cy, cx, cy - r)
      ..close();
  }
}
