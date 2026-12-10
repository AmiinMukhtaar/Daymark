import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/elements/design_kit.dart';
import '../../core/elements/glass_kit.dart';
import '../../core/elements/icons.dart';
import '../../core/elements/photo_image.dart';
import '../../core/utils/date_utils.dart';
import '../../data/repositories/daymark_store.dart';
import '../../services/streak_service.dart';
import '../challenges/photo_viewer_screen.dart';
import 'capture_flow.dart';

/// The action under a challenge: take today's photo, or show that today is
/// done, or explain why nothing can be done yet.
class CaptureCta extends ConsumerWidget {
  const CaptureCta({super.key, required this.stats});

  final ChallengeStats stats;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = GlassPalette.of(context);
    final challenge = stats.challenge;
    final colors = ChallengeColors.of(challenge.colorIndex);

    if (stats.finished) {
      return _InfoRow(
        icon: DzI.sparkle,
        text: stats.completed ? 'Challenge complete!' : 'This challenge has ended',
        color: stats.completed ? p.success : p.textSecondary,
      );
    }

    if (!stats.started) {
      return _InfoRow(
        icon: DzI.calendar,
        text: 'Starts ${shortDate(challenge.startDate)}',
        color: p.textSecondary,
      );
    }

    final today = stats.todayCheckIn;

    // Today is a rest day: the streak is safe, but a photo is still welcome.
    if (stats.restToday && !stats.doneToday) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _InfoRow(
            icon: DzI.moon,
            text: 'Rest day. Your streak is safe.',
            color: p.textSecondary,
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: DzButton(
                  label: 'Undo rest',
                  kind: DzButtonKind.secondary,
                  height: 48,
                  onTap: () => ref
                      .read(daymarkStoreProvider.notifier)
                      .unmarkRestDay(challenge.id, stats.rawDay),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: DzButton(
                  label: 'Take photo',
                  icon: DzI.camera,
                  height: 48,
                  gradient: colors.linear,
                  foreground: Colors.white,
                  onTap: () => CaptureFlow.start(context, ref, challenge),
                ),
              ),
            ],
          ),
        ],
      );
    }

    if (stats.doneToday && today != null) {
      return TapScale(
        onTap: () => Navigator.of(context).push(
          dzRoute(
            PhotoViewerScreen(
              challengeId: challenge.id,
              initialDay: today.dayNumber,
            ),
          ),
        ),
        hoverScale: 1.01,
        pressScale: 0.98,
        borderRadius: BorderRadius.circular(22),
        child: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: p.success.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: p.success.withValues(alpha: 0.3)),
          ),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(15),
                child: SizedBox(
                  width: 52,
                  height: 52,
                  child: PhotoImage(path: today.photo, cacheWidth: 200),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Done for today',
                      style: glassFont(
                        size: 15,
                        weight: FontWeight.w800,
                        color: p.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'See you tomorrow',
                      style: glassFont(
                        size: 12.5,
                        weight: FontWeight.w600,
                        color: p.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                width: 34,
                height: 34,
                margin: const EdgeInsets.only(right: 6),
                decoration: BoxDecoration(
                  color: p.success,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: const DzIcon(
                  DzI.check,
                  size: 18,
                  color: Colors.white,
                  stroke: 2.4,
                ),
              ),
            ],
          ),
        ),
      );
    }

    final capture = DzButton(
      label: "Take today's photo",
      icon: DzI.camera,
      gradient: colors.linear,
      foreground: Colors.white,
      onTap: () => CaptureFlow.start(context, ref, challenge),
    );

    if (!stats.canRestToday) return capture;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        capture,
        const SizedBox(height: 6),
        DzButton(
          label: 'Take a rest day',
          icon: DzI.moon,
          kind: DzButtonKind.ghost,
          height: 44,
          onTap: () => ref
              .read(daymarkStoreProvider.notifier)
              .markRestDay(challenge.id, stats.rawDay),
        ),
      ],
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.text, required this.color});

  final DzI icon;
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final p = GlassPalette.of(context);

    return Container(
      height: 54,
      padding: const EdgeInsets.symmetric(horizontal: 18),
      decoration: BoxDecoration(
        color: p.chipFill,
        borderRadius: BorderRadius.circular(27),
        border: Border.all(color: p.chipBorder),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          DzIcon(icon, size: 19, color: color, stroke: 2),
          const SizedBox(width: 9),
          Flexible(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: glassFont(
                size: 14.5,
                weight: FontWeight.w800,
                color: p.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
