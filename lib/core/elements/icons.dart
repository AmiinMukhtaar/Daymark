import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Daymark's own icon set: one consistent round-cap line style on a 24 x 24
/// grid, drawn with paths so it stays sharp at any size.
enum DzI {
  sun,
  moon,
  target,
  photo,
  settings,
  camera,
  plus,
  minus,
  check,
  chevron,
  back,
  close,
  bell,
  calendar,
  clock,
  flame,
  trash,
  edit,
  chart,
  share,
  lock,
  flip,
  grid,
  sparkle,
  play,
  pause,
  arrow,
}

Path _pathFor(DzI icon) {
  final p = Path();

  switch (icon) {
    case DzI.sun:
      p.addOval(Rect.fromCircle(center: const Offset(12, 12), radius: 4.2));
      for (var i = 0; i < 8; i++) {
        final a = i * math.pi / 4;
        final c = math.cos(a);
        final s = math.sin(a);
        p.moveTo(12 + c * 7.4, 12 + s * 7.4);
        p.lineTo(12 + c * 9.6, 12 + s * 9.6);
      }
      break;

    case DzI.moon:
      p.moveTo(19.6, 14.6);
      p.cubicTo(18.4, 15.2, 17.2, 15.5, 15.9, 15.5);
      p.cubicTo(11.6, 15.5, 8.5, 12.4, 8.5, 8.1);
      p.cubicTo(8.5, 6.8, 8.8, 5.6, 9.4, 4.4);
      p.cubicTo(6, 5.6, 3.6, 8.8, 3.6, 12.6);
      p.cubicTo(3.6, 17.3, 7.4, 21, 12.1, 21);
      p.cubicTo(15.6, 21, 18.6, 18.9, 19.6, 14.6);
      p.close();
      break;

    case DzI.target:
      p.addOval(Rect.fromCircle(center: const Offset(12, 12), radius: 8.4));
      p.addOval(Rect.fromCircle(center: const Offset(12, 12), radius: 4.4));
      p.moveTo(12, 12);
      p.lineTo(12.01, 12);
      break;

    case DzI.photo:
      p.addRRect(
        RRect.fromLTRBR(3.5, 4.5, 20.5, 19.5, const Radius.circular(3.6)),
      );
      p.addOval(Rect.fromCircle(center: const Offset(9, 9.6), radius: 1.7));
      p.moveTo(3.8, 16.4);
      p.lineTo(9, 12.4);
      p.lineTo(13, 15.8);
      p.lineTo(15.8, 13.6);
      p.lineTo(20.2, 17.2);
      break;

    case DzI.settings:
      p.moveTo(4, 7);
      p.lineTo(11.6, 7);
      p.moveTo(16.4, 7);
      p.lineTo(20, 7);
      p.addOval(Rect.fromCircle(center: const Offset(14, 7), radius: 2.4));
      p.moveTo(4, 17);
      p.lineTo(7.6, 17);
      p.moveTo(12.4, 17);
      p.lineTo(20, 17);
      p.addOval(Rect.fromCircle(center: const Offset(10, 17), radius: 2.4));
      break;

    case DzI.camera:
      p.addRRect(
        RRect.fromLTRBR(3.5, 7, 20.5, 19.5, const Radius.circular(3.6)),
      );
      p.moveTo(8.2, 7);
      p.lineTo(9.6, 4.6);
      p.lineTo(14.4, 4.6);
      p.lineTo(15.8, 7);
      p.addOval(Rect.fromCircle(center: const Offset(12, 13.2), radius: 3.4));
      break;

    case DzI.plus:
      p.moveTo(12, 5.5);
      p.lineTo(12, 18.5);
      p.moveTo(5.5, 12);
      p.lineTo(18.5, 12);
      break;

    case DzI.minus:
      p.moveTo(5.5, 12);
      p.lineTo(18.5, 12);
      break;

    case DzI.check:
      p.moveTo(5.2, 12.6);
      p.lineTo(9.8, 17.2);
      p.lineTo(18.8, 7.4);
      break;

    case DzI.chevron:
      p.moveTo(9.5, 6);
      p.lineTo(15.5, 12);
      p.lineTo(9.5, 18);
      break;

    case DzI.back:
      p.moveTo(14.5, 6);
      p.lineTo(8.5, 12);
      p.lineTo(14.5, 18);
      break;

    case DzI.close:
      p.moveTo(6, 6);
      p.lineTo(18, 18);
      p.moveTo(18, 6);
      p.lineTo(6, 18);
      break;

    case DzI.bell:
      p.moveTo(5.6, 17);
      p.cubicTo(7, 15.8, 7, 14.4, 7, 11);
      p.cubicTo(7, 8.2, 9.2, 6, 12, 6);
      p.cubicTo(14.8, 6, 17, 8.2, 17, 11);
      p.cubicTo(17, 14.4, 17, 15.8, 18.4, 17);
      p.close();
      p.moveTo(12, 3.6);
      p.lineTo(12, 6);
      p.moveTo(10, 19.6);
      p.cubicTo(10.4, 20.8, 13.6, 20.8, 14, 19.6);
      break;

    case DzI.calendar:
      p.addRRect(RRect.fromLTRBR(4, 5.5, 20, 20, const Radius.circular(4.4)));
      p.moveTo(4, 10.2);
      p.lineTo(20, 10.2);
      p.moveTo(8.2, 3.5);
      p.lineTo(8.2, 7.3);
      p.moveTo(15.8, 3.5);
      p.lineTo(15.8, 7.3);
      p.moveTo(8.6, 14.4);
      p.lineTo(8.61, 14.4);
      p.moveTo(12, 14.4);
      p.lineTo(12.01, 14.4);
      p.moveTo(15.4, 14.4);
      p.lineTo(15.41, 14.4);
      break;

    case DzI.clock:
      p.addOval(Rect.fromCircle(center: const Offset(12, 12), radius: 8.2));
      p.moveTo(12, 7.6);
      p.lineTo(12, 12);
      p.lineTo(15.2, 13.9);
      break;

    case DzI.flame:
      p.moveTo(12, 3.2);
      p.cubicTo(13.5, 6.5, 18.5, 8.8, 18.5, 14.2);
      p.cubicTo(18.5, 17.8, 15.6, 20.6, 12, 20.6);
      p.cubicTo(8.4, 20.6, 5.5, 17.8, 5.5, 14.2);
      p.cubicTo(5.5, 11.8, 6.8, 10.2, 8.2, 9);
      p.cubicTo(8.6, 10.8, 9.5, 11.6, 10.4, 11.8);
      p.cubicTo(10.2, 8.8, 10.6, 5.6, 12, 3.2);
      p.close();
      break;

    case DzI.trash:
      p.moveTo(4.5, 7);
      p.lineTo(19.5, 7);
      p.moveTo(9.5, 7);
      p.lineTo(10.3, 4.5);
      p.lineTo(13.7, 4.5);
      p.lineTo(14.5, 7);
      p.moveTo(6.5, 7);
      p.lineTo(7.4, 19.2);
      p.cubicTo(7.45, 19.9, 8, 20.4, 8.7, 20.4);
      p.lineTo(15.3, 20.4);
      p.cubicTo(16, 20.4, 16.55, 19.9, 16.6, 19.2);
      p.lineTo(17.5, 7);
      break;

    case DzI.edit:
      p.moveTo(4.8, 19.2);
      p.lineTo(5.6, 15.2);
      p.lineTo(15.9, 4.9);
      p.lineTo(19.1, 8.1);
      p.lineTo(8.8, 18.4);
      p.close();
      p.moveTo(13.6, 7.2);
      p.lineTo(16.8, 10.4);
      break;

    case DzI.chart:
      p.moveTo(6, 19);
      p.lineTo(6, 12);
      p.moveTo(12, 19);
      p.lineTo(12, 5.5);
      p.moveTo(18, 19);
      p.lineTo(18, 9.5);
      break;

    case DzI.share:
      p.moveTo(12, 15);
      p.lineTo(12, 4.5);
      p.moveTo(8, 8.3);
      p.lineTo(12, 4.3);
      p.lineTo(16, 8.3);
      p.moveTo(6, 12.5);
      p.lineTo(6, 19);
      p.lineTo(18, 19);
      p.lineTo(18, 12.5);
      break;

    case DzI.lock:
      p.addRRect(RRect.fromLTRBR(6, 10.6, 18, 20, const Radius.circular(3.2)));
      p.moveTo(8.6, 10.6);
      p.lineTo(8.6, 8.2);
      p.cubicTo(8.6, 4.6, 15.4, 4.6, 15.4, 8.2);
      p.lineTo(15.4, 10.6);
      break;

    case DzI.flip:
      p.moveTo(5, 9);
      p.cubicTo(6.4, 5.6, 10.8, 4, 14.4, 5.6);
      p.cubicTo(16.4, 6.5, 17.8, 8, 18.6, 9.8);
      p.moveTo(14.4, 10);
      p.lineTo(18.8, 10);
      p.lineTo(18.8, 5.6);
      p.moveTo(19, 15);
      p.cubicTo(17.6, 18.4, 13.2, 20, 9.6, 18.4);
      p.cubicTo(7.6, 17.5, 6.2, 16, 5.4, 14.2);
      p.moveTo(9.6, 14);
      p.lineTo(5.2, 14);
      p.lineTo(5.2, 18.4);
      break;

    case DzI.grid:
      p.addRRect(RRect.fromLTRBR(4, 4, 20, 20, const Radius.circular(3.4)));
      p.moveTo(9.4, 4);
      p.lineTo(9.4, 20);
      p.moveTo(14.6, 4);
      p.lineTo(14.6, 20);
      p.moveTo(4, 9.4);
      p.lineTo(20, 9.4);
      p.moveTo(4, 14.6);
      p.lineTo(20, 14.6);
      break;

    case DzI.sparkle:
      p.moveTo(12, 3.5);
      p.cubicTo(12.6, 8.3, 15.7, 11.4, 20.5, 12);
      p.cubicTo(15.7, 12.6, 12.6, 15.7, 12, 20.5);
      p.cubicTo(11.4, 15.7, 8.3, 12.6, 3.5, 12);
      p.cubicTo(8.3, 11.4, 11.4, 8.3, 12, 3.5);
      p.close();
      break;

    case DzI.play:
      p.moveTo(8, 5.6);
      p.lineTo(18.6, 12);
      p.lineTo(8, 18.4);
      p.close();
      break;

    case DzI.pause:
      p.moveTo(9, 6);
      p.lineTo(9, 18);
      p.moveTo(15, 6);
      p.lineTo(15, 18);
      break;

    case DzI.arrow:
      p.moveTo(5, 12);
      p.lineTo(19, 12);
      p.moveTo(13.2, 6.2);
      p.lineTo(19, 12);
      p.lineTo(13.2, 17.8);
      break;
  }

  return p;
}

class _IconPainter extends CustomPainter {
  _IconPainter(this.icon, this.color, this.stroke, this.fill);

  final DzI icon;
  final Color color;
  final double stroke;
  final bool fill;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24);

    final path = _pathFor(icon);

    if (fill) {
      canvas.drawPath(
        path,
        Paint()
          ..color = color.withValues(alpha: 0.28)
          ..style = PaintingStyle.fill,
      );
    }

    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_IconPainter old) =>
      old.icon != icon ||
      old.color != color ||
      old.stroke != stroke ||
      old.fill != fill;
}

class DzIcon extends StatelessWidget {
  const DzIcon(
    this.icon, {
    super.key,
    this.size = 22,
    this.color,
    this.stroke = 1.8,
    this.fill = false,
  });

  final DzI icon;
  final double size;
  final Color? color;
  final double stroke;

  /// Adds a soft tinted fill inside the outline (used for the flame).
  final bool fill;

  @override
  Widget build(BuildContext context) {
    final c = color ?? IconTheme.of(context).color ?? Colors.black;

    return CustomPaint(
      size: Size.square(size),
      painter: _IconPainter(icon, c, stroke, fill),
    );
  }
}
