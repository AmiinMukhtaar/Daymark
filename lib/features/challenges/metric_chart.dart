import 'dart:ui' show PathMetric;

import 'package:flutter/material.dart';

import '../../core/elements/design_kit.dart';
import '../../core/elements/glass_kit.dart';
import '../../core/utils/format_utils.dart';
import '../../data/models/challenge.dart';
import '../../data/models/check_in.dart';

/// A line chart of the number tracked with each photo (weight, minutes...).
class MetricChart extends StatelessWidget {
  const MetricChart({
    super.key,
    required this.challenge,
    required this.items,
    required this.colors,
  });

  final Challenge challenge;
  final List<CheckIn> items;
  final ChallengeColors colors;

  @override
  Widget build(BuildContext context) {
    final p = GlassPalette.of(context);

    final data = items.where((c) => c.metric != null).toList()
      ..sort((a, b) => a.dayNumber.compareTo(b.dayNumber));

    final unit = (challenge.metricUnit ?? '').isEmpty
        ? ''
        : ' ${challenge.metricUnit}';

    if (data.length < 2) {
      return DzCard(
        radius: 28,
        padding: const EdgeInsets.all(18),
        child: Row(
          children: [
            Expanded(
              child: Text(
                'Add ${challenge.metricName ?? 'a number'} to at least two photos to see your chart.',
                style: glassFont(
                  size: 13.5,
                  weight: FontWeight.w600,
                  color: p.textSecondary,
                  height: 1.4,
                ),
              ),
            ),
          ],
        ),
      );
    }

    final first = data.first.metric!;
    final last = data.last.metric!;
    final delta = last - first;
    final sign = delta > 0 ? '+' : (delta < 0 ? '−' : '');

    return DzCard(
      radius: 28,
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      challenge.metricName ?? 'Progress',
                      style: glassFont(
                        size: 16,
                        weight: FontWeight.w900,
                        color: p.textPrimary,
                        letterSpacing: -0.3,
                      ),
                    ),
                    Text(
                      'Day ${data.first.dayNumber} to day ${data.last.dayNumber}',
                      style: glassFont(
                        size: 12.5,
                        weight: FontWeight.w600,
                        color: p.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '${formatNumber(last)}$unit',
                    style: glassFont(
                      size: 20,
                      weight: FontWeight.w900,
                      color: p.textPrimary,
                      letterSpacing: -0.4,
                    ),
                  ),
                  Text(
                    '$sign${formatNumber(delta.abs())}$unit since the start',
                    style: glassFont(
                      size: 12.5,
                      weight: FontWeight.w700,
                      color: colors.start,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 140,
            child: TweenAnimationBuilder<double>(
              key: ValueKey('${data.length}-${data.last.metric}'),
              tween: Tween<double>(begin: 0, end: 1),
              duration: const Duration(milliseconds: 900),
              curve: Curves.easeOutCubic,
              builder: (context, v, _) => CustomPaint(
                size: Size.infinite,
                painter: _LinePainter(
                  data: data,
                  progress: v,
                  colors: colors,
                  grid: p.textPrimary.withValues(alpha: 0.08),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LinePainter extends CustomPainter {
  const _LinePainter({
    required this.data,
    required this.progress,
    required this.colors,
    required this.grid,
  });

  final List<CheckIn> data;
  final double progress;
  final ChallengeColors colors;
  final Color grid;

  @override
  void paint(Canvas canvas, Size size) {
    const padX = 8.0;
    const padY = 12.0;

    for (var i = 0; i < 3; i++) {
      final y = padY + (size.height - padY * 2) * i / 2;
      canvas.drawLine(
        Offset(0, y),
        Offset(size.width, y),
        Paint()
          ..color = grid
          ..strokeWidth = 1,
      );
    }

    var minV = data.first.metric!;
    var maxV = minV;
    for (final c in data) {
      if (c.metric! < minV) minV = c.metric!;
      if (c.metric! > maxV) maxV = c.metric!;
    }
    final range = (maxV - minV).abs() < 0.0001 ? 1.0 : maxV - minV;

    final minDay = data.first.dayNumber;
    final maxDay = data.last.dayNumber;
    final dayRange = (maxDay - minDay) == 0 ? 1 : (maxDay - minDay);

    final points = <Offset>[
      for (final c in data)
        Offset(
          padX + (size.width - padX * 2) * (c.dayNumber - minDay) / dayRange,
          padY + (size.height - padY * 2) * (1 - (c.metric! - minV) / range),
        ),
    ];

    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (var i = 1; i < points.length; i++) {
      final prev = points[i - 1];
      final cur = points[i];
      final mid = (prev.dx + cur.dx) / 2;
      path.cubicTo(mid, prev.dy, mid, cur.dy, cur.dx, cur.dy);
    }

    final rect = Offset.zero & size;
    final PathMetric metric = path.computeMetrics().first;
    final drawn = metric.extractPath(0, metric.length * progress);

    final fill = Path.from(drawn);
    final end = metric.getTangentForOffset(metric.length * progress)?.position ??
        points.last;
    fill
      ..lineTo(end.dx, size.height)
      ..lineTo(points.first.dx, size.height)
      ..close();

    canvas.drawPath(
      fill,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            colors.start.withValues(alpha: 0.28),
            colors.start.withValues(alpha: 0),
          ],
        ).createShader(rect),
    );

    canvas.drawPath(
      drawn,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.4
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..shader = colors.linear.createShader(rect),
    );

    for (var i = 0; i < points.length; i++) {
      final reveal = progress * (points.length - 1) >= i - 0.01;
      if (!reveal) continue;

      final isLast = i == points.length - 1;
      canvas.drawCircle(
        points[i],
        isLast ? 6 : 3.6,
        Paint()..color = isLast ? colors.end : colors.start,
      );

      if (isLast) {
        canvas.drawCircle(
          points[i],
          2.6,
          Paint()..color = Colors.white,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_LinePainter old) =>
      old.progress != progress || old.data != data || old.colors != colors;
}
