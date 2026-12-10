import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/elements/design_kit.dart';
import '../../core/elements/glass_kit.dart';
import '../../core/elements/icons.dart';
import '../../core/elements/photo_image.dart';
import '../../core/utils/date_utils.dart';
import '../../data/models/challenge.dart';
import '../../services/streak_service.dart';
import '../capture/capture_flow.dart';

/// The picture behind a challenge: its latest photo (or its colour and
/// emoji) with a fade. The big version is used on the detail page; the
/// [mini] version is the small thumbnail on the challenge card. Both are
/// wrapped in a Hero, so it flies smoothly between the two.
class ChallengeCover extends StatelessWidget {
  const ChallengeCover({
    super.key,
    required this.challenge,
    this.photo,
    this.radius = 30,
    this.mini = false,
  });

  final Challenge challenge;
  final String? photo;
  final double radius;

  /// A small thumbnail: the emoji sits in the middle instead of a big
  /// watermark in the corner.
  final bool mini;

  @override
  Widget build(BuildContext context) {
    final colors = ChallengeColors.of(challenge.colorIndex);

    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: Stack(
        fit: StackFit.expand,
        children: [
          DecoratedBox(decoration: BoxDecoration(gradient: colors.linear)),
          if (photo != null)
            PhotoImage(path: photo!, cacheWidth: mini ? 300 : 900)
          else if (mini)
            Center(
              child: Text(challenge.emoji, style: const TextStyle(fontSize: 36)),
            )
          else
            Positioned(
              right: -8,
              bottom: -14,
              child: Opacity(
                opacity: 0.25,
                child: Text(
                  challenge.emoji,
                  style: const TextStyle(fontSize: 120),
                ),
              ),
            ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.black.withValues(alpha: mini ? 0 : 0.06),
                  Colors.black.withValues(alpha: mini ? 0.18 : 0.58),
                ],
              ),
            ),
          ),
          if (mini && photo != null)
            Positioned(
              left: 6,
              bottom: 6,
              child: Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.4),
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Text(
                  challenge.emoji,
                  style: const TextStyle(fontSize: 15),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// A compact challenge row: thumbnail, name, day count, one bar per day and
/// a quick action on the right. Tinted with the challenge's own colour.
class ChallengeCard extends ConsumerWidget {
  const ChallengeCard({super.key, required this.stats, required this.onTap});

  final ChallengeStats stats;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = GlassPalette.of(context);
    final c = stats.challenge;
    final colors = ChallengeColors.of(c.colorIndex);

    final String status;
    if (stats.completed) {
      status = 'Completed · ${stats.doneCount}/${stats.total} photos';
    } else if (stats.finished) {
      status = 'Ended · ${stats.doneCount}/${stats.total} photos';
    } else if (!stats.started) {
      status = 'Starts ${shortDate(c.startDate)}';
    } else {
      status = 'Day ${stats.dayNumber} of ${stats.total}';
    }

    final Widget trailing;
    if (stats.canCapture) {
      trailing = DzIconButton(
        icon: DzI.camera,
        size: 46,
        tooltip: "Take today's photo",
        background: colors.end,
        iconColor: Colors.white,
        onTap: () => CaptureFlow.start(context, ref, c),
      );
    } else if (stats.doneToday) {
      trailing = Container(
        width: 46,
        height: 46,
        decoration: BoxDecoration(
          color: p.success.withValues(alpha: 0.16),
          shape: BoxShape.circle,
        ),
        alignment: Alignment.center,
        child: DzIcon(DzI.check, size: 22, color: p.success, stroke: 2.5),
      );
    } else if (stats.completed) {
      trailing = Container(
        width: 46,
        height: 46,
        decoration: BoxDecoration(
          gradient: colors.linear,
          shape: BoxShape.circle,
        ),
        alignment: Alignment.center,
        child: const DzIcon(DzI.sparkle, size: 22, color: Colors.white),
      );
    } else {
      trailing = SizedBox(
        width: 46,
        height: 46,
        child: Center(
          child: DzIcon(DzI.chevron, size: 22, color: p.textSecondary),
        ),
      );
    }

    return DzCard(
      onTap: onTap,
      radius: 28,
      tint: colors.start,
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          SizedBox(
            width: 84,
            height: 84,
            child: Hero(
              tag: 'cover-${c.id}',
              child: ChallengeCover(
                challenge: c,
                photo: stats.latestPhoto,
                radius: 22,
                mini: true,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  c.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: glassFont(
                    size: 17,
                    weight: FontWeight.w900,
                    color: p.textPrimary,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 3),
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        status,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: glassFont(
                          size: 12.5,
                          weight: FontWeight.w600,
                          color: p.textSecondary,
                        ),
                      ),
                    ),
                    if (stats.currentStreak > 0 && !stats.finished) ...[
                      const SizedBox(width: 8),
                      DzIcon(
                        DzI.flame,
                        size: 14,
                        color: p.warning,
                        stroke: 1.9,
                        fill: true,
                      ),
                      const SizedBox(width: 2),
                      Text(
                        '${stats.currentStreak}',
                        style: glassFont(
                          size: 12.5,
                          weight: FontWeight.w900,
                          color: p.warning,
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 7,
                  child: CustomPaint(
                    painter: _StripPainter(
                      stats: stats,
                      colors: colors,
                      track: p.textPrimary.withValues(
                        alpha: p.isDark ? 0.14 : 0.1,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          trailing,
        ],
      ),
    );
  }
}

/// One thin bar per day, coloured as the days are done. Very long
/// challenges fall back to one continuous progress bar.
class _StripPainter extends CustomPainter {
  const _StripPainter({
    required this.stats,
    required this.colors,
    required this.track,
  });

  final ChallengeStats stats;
  final ChallengeColors colors;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    final total = stats.total;
    final radius = Radius.circular(size.height / 2);

    if (total > 40) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(Offset.zero & size, radius),
        Paint()..color = track,
      );

      final w = size.width * stats.progress;
      if (w > 0) {
        final rect = Rect.fromLTWH(0, 0, w, size.height);
        canvas.drawRRect(
          RRect.fromRectAndRadius(rect, radius),
          Paint()..shader = colors.linear.createShader(rect),
        );
      }
      return;
    }

    final gap = total > 30 ? 2.0 : 3.0;
    final w = (size.width - gap * (total - 1)) / total;

    for (var i = 0; i < total; i++) {
      final day = i + 1;
      final status = stats.statusOf(day);

      final Color color;
      switch (status) {
        case DayStatus.done:
          color = Color.lerp(
            colors.start,
            colors.end,
            total == 1 ? 0 : i / (total - 1),
          )!;
          break;
        case DayStatus.rest:
          color = colors.start.withValues(alpha: 0.4);
          break;
        case DayStatus.today:
          color = colors.start.withValues(alpha: 0.55);
          break;
        case DayStatus.missed:
          color = track.withValues(alpha: track.a * 0.55);
          break;
        case DayStatus.upcoming:
          color = track;
          break;
      }

      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(i * (w + gap), 0, w, size.height),
          radius,
        ),
        Paint()..color = color,
      );
    }
  }

  @override
  bool shouldRepaint(_StripPainter old) => true;
}
