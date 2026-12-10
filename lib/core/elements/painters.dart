import 'dart:math' as math;

import 'package:flutter/material.dart';

/// A ring split into one segment per day. Done days are filled with a
/// gradient. [progress] (0..1) sweeps the filled segments in.
class SegmentRingPainter extends CustomPainter {
  SegmentRingPainter({
    required this.flags,
    required this.progress,
    required this.colors,
    required this.track,
    required this.strokeWidth,
    this.currentIndex,
  });

  final List<bool> flags;
  final double progress;
  final List<Color> colors;
  final Color track;
  final double strokeWidth;

  /// The segment for today (drawn as a soft highlight while it is empty).
  final int? currentIndex;

  @override
  void paint(Canvas canvas, Size size) {
    final n = flags.length;
    if (n == 0) return;

    final radius = (size.shortestSide - strokeWidth) / 2;
    final center = size.center(Offset.zero);
    final arcRect = Rect.fromCircle(center: center, radius: radius);

    final shader = SweepGradient(
      colors: [colors.first, colors.last, colors.first],
      transform: const GradientRotation(-math.pi / 2),
    ).createShader(arcRect);

    final trackPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..color = track;

    final fillPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..shader = shader;

    // Too many days for separate segments: draw one continuous ring.
    if (n > 60) {
      trackPaint.strokeCap = StrokeCap.round;
      fillPaint.strokeCap = StrokeCap.round;
      canvas.drawArc(arcRect, 0, math.pi * 2, false, trackPaint);

      final done = flags.where((f) => f).length;
      final sweep = math.pi * 2 * (done / n) * progress;
      if (sweep > 0) {
        canvas.drawArc(arcRect, -math.pi / 2, sweep, false, fillPaint);
      }
      return;
    }

    final step = math.pi * 2 / n;
    const gapFraction = 0.2;

    var sweep = step * (1 - gapFraction);
    var round = n <= 40;
    var comp = 0.0;

    if (round) {
      comp = strokeWidth / radius;
      sweep -= comp;
      if (sweep < 0.02) {
        round = false;
        comp = 0;
        sweep = step * (1 - gapFraction);
      }
    }

    final cap = round ? StrokeCap.round : StrokeCap.butt;
    trackPaint.strokeCap = cap;
    fillPaint.strokeCap = cap;

    final shown = (n * progress).ceil();

    for (var i = 0; i < n; i++) {
      final start = -math.pi / 2 + i * step + (step - sweep) / 2;

      canvas.drawArc(arcRect, start, sweep, false, trackPaint);

      if (flags[i] && i < shown) {
        canvas.drawArc(arcRect, start, sweep, false, fillPaint);
      } else if (i == currentIndex && !flags[i]) {
        canvas.drawArc(
          arcRect,
          start,
          sweep,
          false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = strokeWidth
            ..strokeCap = cap
            ..color = colors.first.withValues(alpha: 0.5),
        );
      }
    }
  }

  @override
  bool shouldRepaint(SegmentRingPainter old) =>
      old.progress != progress ||
      old.track != track ||
      old.strokeWidth != strokeWidth ||
      old.currentIndex != currentIndex ||
      old.colors != colors ||
      !_sameFlags(old.flags, flags);

  static bool _sameFlags(List<bool> a, List<bool> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}

// Confetti

class ConfettiParticle {
  const ConfettiParticle({
    required this.vx,
    required this.vy,
    required this.rot,
    required this.spin,
    required this.size,
    required this.color,
    required this.circle,
  });

  final double vx;
  final double vy;
  final double rot;
  final double spin;
  final double size;
  final Color color;
  final bool circle;
}

List<ConfettiParticle> buildConfetti({
  required List<Color> colors,
  int count = 110,
  int seed = 7,
}) {
  final r = math.Random(seed);

  return List.generate(count, (i) {
    return ConfettiParticle(
      vx: (r.nextDouble() - 0.5) * 760,
      vy: -120 - r.nextDouble() * 620,
      rot: r.nextDouble() * math.pi * 2,
      spin: (r.nextDouble() - 0.5) * 14,
      size: 6 + r.nextDouble() * 8,
      color: colors[r.nextInt(colors.length)],
      circle: r.nextBool(),
    );
  });
}

class ConfettiPainter extends CustomPainter {
  ConfettiPainter({required this.particles, required this.t});

  final List<ConfettiParticle> particles;

  /// 0..1 across the whole animation.
  final double t;

  static const double _seconds = 3.6;
  static const double _gravity = 980;

  @override
  void paint(Canvas canvas, Size size) {
    final s = t * _seconds;
    final origin = Offset(size.width / 2, size.height * 0.34);
    final fade = t > 0.72 ? (1 - (t - 0.72) / 0.28) : 1.0;

    for (final p in particles) {
      final x = origin.dx + p.vx * s;
      final y = origin.dy + p.vy * s + 0.5 * _gravity * s * s;

      if (y > size.height + 40 || x < -40 || x > size.width + 40) continue;

      final paint = Paint()..color = p.color.withValues(alpha: fade);

      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(p.rot + p.spin * s);

      if (p.circle) {
        canvas.drawCircle(Offset.zero, p.size / 2, paint);
      } else {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset.zero,
              width: p.size,
              height: p.size * 0.5,
            ),
            const Radius.circular(2),
          ),
          paint,
        );
      }

      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(ConfettiPainter old) => old.t != t;
}

// Empty state picture

/// Three photo frames floating over a row of days that fill up one by one.
class EmptyFramesPainter extends CustomPainter {
  const EmptyFramesPainter({
    required this.t,
    required this.ink,
    required this.paper,
    required this.accent,
  });

  /// Looping animation value, 0..1.
  final double t;
  final Color ink;
  final Color paper;
  final Color accent;

  double _wave(double turns, [double phase = 0]) =>
      math.sin(2 * math.pi * (t * turns + phase));

  @override
  void paint(Canvas canvas, Size size) {
    final s = math
        .min(size.width / 320, size.height / 230)
        .clamp(0.6, 1.4)
        .toDouble();
    final cx = size.width / 2;
    final cy = size.height * 0.44;

    // Soft drifting circles behind everything.
    void orb(double r, double a, double x, double y) => canvas.drawCircle(
      Offset(x * size.width, y * size.height),
      r,
      Paint()..color = ink.withValues(alpha: a),
    );
    orb(72 * s, 0.05, 0.2 + 0.03 * _wave(1), 0.4 + 0.05 * _wave(1, 0.25));
    orb(56 * s, 0.05, 0.82 - 0.03 * _wave(1, 0.5), 0.6 - 0.05 * _wave(1, 0.1));

    _frame(
      canvas,
      Offset(cx - 86 * s, cy + 12 * s + 5 * s * _wave(1, 0.3)),
      72 * s,
      96 * s,
      -0.2 + 0.03 * _wave(1, 0.2),
    );
    _frame(
      canvas,
      Offset(cx + 86 * s, cy + 8 * s + 5 * s * _wave(1, 0.7)),
      72 * s,
      96 * s,
      0.18 + 0.03 * _wave(1, 0.6),
    );
    _frame(
      canvas,
      Offset(cx, cy + 4 * s * _wave(1)),
      108 * s,
      142 * s,
      0,
    );

    // A week of days filling up.
    final phase = (t * 8) % 8;
    final filled = phase.floor();
    final rowY = size.height - 22 * s;

    for (var i = 0; i < 7; i++) {
      final dx = cx + (i - 3) * 20 * s;
      final center = Offset(dx, rowY);

      if (i < filled) {
        canvas.drawCircle(center, 6 * s, Paint()..color = accent);
      } else {
        canvas.drawCircle(
          center,
          6 * s,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.6
            ..color = ink.withValues(alpha: 0.22),
        );
      }
    }
  }

  void _frame(Canvas canvas, Offset c, double w, double h, double angle) {
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(angle);

    final rect = Rect.fromCenter(center: Offset.zero, width: w, height: h);
    final r = RRect.fromRectAndRadius(rect, Radius.circular(w * 0.14));

    canvas.drawRRect(
      r.shift(const Offset(0, 9)),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.16)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
    );
    canvas.drawRRect(r, Paint()..color = paper);
    canvas.drawRRect(
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = ink.withValues(alpha: 0.12),
    );

    final inner = Rect.fromLTWH(
      rect.left + w * 0.09,
      rect.top + w * 0.09,
      w * 0.82,
      h * 0.68,
    );
    final innerR = RRect.fromRectAndRadius(inner, Radius.circular(w * 0.09));

    canvas.drawRRect(
      innerR,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [accent, accent.withValues(alpha: 0.55)],
        ).createShader(inner),
    );

    canvas.save();
    canvas.clipRRect(innerR);
    canvas.drawCircle(
      Offset(inner.right - inner.width * 0.24, inner.top + inner.height * 0.24),
      inner.width * 0.09,
      Paint()..color = Colors.white.withValues(alpha: 0.7),
    );
    canvas.drawPath(
      Path()
        ..moveTo(inner.left, inner.bottom)
        ..lineTo(inner.left + inner.width * 0.34, inner.top + inner.height * 0.46)
        ..lineTo(inner.left + inner.width * 0.55, inner.top + inner.height * 0.7)
        ..lineTo(inner.left + inner.width * 0.76, inner.top + inner.height * 0.4)
        ..lineTo(inner.right, inner.bottom)
        ..close(),
      Paint()..color = Colors.white.withValues(alpha: 0.38),
    );
    canvas.restore();

    final line = Paint()
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 3.2
      ..color = ink.withValues(alpha: 0.2);
    final lineY = inner.bottom + (rect.bottom - inner.bottom) * 0.5;
    canvas.drawLine(
      Offset(inner.left + 4, lineY),
      Offset(inner.left + inner.width * 0.6, lineY),
      line,
    );

    canvas.restore();
  }

  @override
  bool shouldRepaint(EmptyFramesPainter old) =>
      old.t != t ||
      old.ink != ink ||
      old.paper != paper ||
      old.accent != accent;
}
