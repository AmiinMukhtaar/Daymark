import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/elements/design_kit.dart';
import '../../core/elements/glass_kit.dart';
import '../../core/elements/icons.dart';
import '../../core/elements/photo_image.dart';
import '../../core/elements/reveal.dart';
import '../../core/utils/date_utils.dart';
import '../../data/repositories/daymark_store.dart';
import '../../data/models/challenge.dart';
import '../../services/share_service.dart';
import '../../services/streak_service.dart';
import '../capture/capture_cta.dart';
import '../capture/capture_flow.dart';
import 'challenge_card.dart';
import 'metric_chart.dart';
import 'create_challenge_screen.dart';
import 'photo_viewer_screen.dart';

class ChallengeDetailScreen extends ConsumerWidget {
  const ChallengeDetailScreen({super.key, required this.challengeId});

  final String challengeId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(daymarkStoreProvider);
    final matches = data.challenges.where((c) => c.id == challengeId);

    // The challenge was just deleted and the page is closing.
    if (matches.isEmpty) {
      return const Scaffold(backgroundColor: Colors.transparent);
    }

    final challenge = matches.first;
    final stats = StreakService.compute(challenge, data.checkIns);
    final colors = ChallengeColors.of(challenge.colorIndex);

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: GlassBackground(
        child: DzScrollPage(
          bottomPadding: 48,
          builder: (context, layout) {
            final p = GlassPalette.of(context);

            final cover = SizedBox(
              height: layout.isCompact ? 230 : 280,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: Hero(
                      tag: 'cover-${challenge.id}',
                      child: ChallengeCover(
                        challenge: challenge,
                        photo: stats.latestPhoto,
                        radius: 34,
                      ),
                    ),
                  ),
                  Positioned(
                    left: 22,
                    right: 22,
                    bottom: 20,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          challenge.emoji,
                          style: const TextStyle(fontSize: 34),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          challenge.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: glassFont(
                            size: 28,
                            weight: FontWeight.w900,
                            color: Colors.white,
                            letterSpacing: -0.8,
                            height: 1.1,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${challenge.totalDays} days · started ${shortDate(challenge.startDate)}',
                          style: glassFont(
                            size: 13.5,
                            weight: FontWeight.w600,
                            color: Colors.white.withValues(alpha: 0.82),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );

            final percent = (stats.progress * 100).round();

            final statsRow = Row(
              children: [
                Expanded(
                  child: _StatTile(
                    label: 'Day',
                    value: '${stats.dayNumber}/${stats.total}',
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _StatTile(
                    label: 'Streak',
                    value: '${stats.currentStreak}',
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _StatTile(label: 'Best', value: '${stats.bestStreak}'),
                ),
                const SizedBox(width: 10),
                Expanded(child: _StatTile(label: 'Done', value: '$percent%')),
              ],
            );

            final ring = DzRing(
              flags: stats.doneFlags,
              size: 180,
              stroke: 11,
              colors: colors.gradient,
              currentIndex: stats.todayIndex,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${stats.doneCount}',
                    style: glassFont(
                      size: 48,
                      weight: FontWeight.w900,
                      color: p.textPrimary,
                      letterSpacing: -1.5,
                      height: 1,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'of ${stats.total} days',
                    style: glassFont(
                      size: 12.5,
                      weight: FontWeight.w700,
                      color: p.textSecondary,
                    ),
                  ),
                ],
              ),
            );

            final progressCard = DzCard(
              elevated: true,
              radius: 32,
              padding: const EdgeInsets.all(22),
              child: LayoutBuilder(
                builder: (context, box) {
                  final wide = box.maxWidth >= 520;

                  final side = Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        stats.finished
                            ? (stats.completed
                                  ? 'You finished it!'
                                  : 'Challenge ended')
                            : stats.started
                            ? '${stats.total - stats.dayNumber} days to go'
                            : 'Not started yet',
                        textAlign: wide ? TextAlign.start : TextAlign.center,
                        style: glassFont(
                          size: 20,
                          weight: FontWeight.w900,
                          color: p.textPrimary,
                          letterSpacing: -0.4,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        stats.missedCount == 0
                            ? 'No missed days so far'
                            : '${stats.missedCount} missed ${stats.missedCount == 1 ? 'day' : 'days'}',
                        textAlign: wide ? TextAlign.start : TextAlign.center,
                        style: glassFont(
                          size: 13.5,
                          weight: FontWeight.w600,
                          color: p.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 18),
                      CaptureCta(stats: stats),
                    ],
                  );

                  if (wide) {
                    return Row(
                      children: [
                        ring,
                        const SizedBox(width: 28),
                        Expanded(child: side),
                      ],
                    );
                  }

                  return Column(
                    children: [ring, const SizedBox(height: 22), side],
                  );
                },
              ),
            );

            final days = GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: stats.total,
              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 78,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 0.82,
              ),
              itemBuilder: (context, i) {
                final day = i + 1;

                return _DayCell(
                  day: day,
                  status: stats.statusOf(day),
                  photo: stats.checkInFor(day)?.photo,
                  colors: colors,
                  onTap: () {
                    final status = stats.statusOf(day);

                    if (status == DayStatus.done) {
                      Navigator.of(context).push(
                        dzRoute(
                          PhotoViewerScreen(
                            challengeId: challenge.id,
                            initialDay: day,
                          ),
                        ),
                      );
                    } else if (status == DayStatus.today) {
                      CaptureFlow.start(context, ref, challenge);
                    } else if (status == DayStatus.missed) {
                      CaptureFlow.startForDay(context, ref, challenge, day);
                    }
                  },
                );
              },
            );

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    DzIconButton(
                      icon: DzI.back,
                      tooltip: 'Back',
                      onTap: () => Navigator.of(context).maybePop(),
                    ),
                    const Spacer(),
                    DzIconButton(
                      icon: DzI.edit,
                      tooltip: 'Edit challenge',
                      onTap: () => Navigator.of(context).push(
                        dzRoute(CreateChallengeScreen(challenge: challenge)),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Reveal(child: cover),
                const SizedBox(height: 16),
                Reveal(index: 1, child: statsRow),
                const SizedBox(height: 16),
                Reveal(index: 2, child: progressCard),
                if (challenge.hasMetric) ...[
                  const SizedBox(height: 16),
                  Reveal(
                    index: 3,
                    child: MetricChart(
                      challenge: challenge,
                      items: stats.checkIns,
                      colors: colors,
                    ),
                  ),
                ],
                if (stats.doneCount >= 1) ...[
                  const SizedBox(height: 16),
                  DzButton(
                    label: 'Share your progress',
                    icon: DzI.share,
                    kind: DzButtonKind.secondary,
                    onTap: () => _shareProgress(context, challenge, stats, colors),
                  ),
                ],
                if (stats.finished) ...[
                  const SizedBox(height: 16),
                  DzButton(
                    label: 'Restart this challenge',
                    icon: DzI.flame,
                    kind: DzButtonKind.secondary,
                    onTap: () => Navigator.of(context).push(
                      dzRoute(
                        CreateChallengeScreen(
                          preset: ChallengePreset(
                            challenge.title,
                            challenge.emoji,
                            challenge.totalDays,
                            colorIndex: challenge.colorIndex,
                            allowRest: challenge.allowRest,
                            metricName: challenge.metricName,
                            metricUnit: challenge.metricUnit,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 28),
                const DzSectionHeader(title: 'Every day'),
                if (stats.missedCount > 0) ...[
                  const SizedBox(height: 4),
                  Text(
                    'Tap a missed day to add its photo.',
                    style: glassFont(
                      size: 12.5,
                      weight: FontWeight.w600,
                      color: p.textSecondary,
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                Reveal(index: 3, child: days),
                const SizedBox(height: 32),
                DzButton(
                  label: 'Delete challenge',
                  icon: DzI.trash,
                  kind: DzButtonKind.danger,
                  onTap: () async {
                    final navigator = Navigator.of(context);
                    final store = ref.read(daymarkStoreProvider.notifier);

                    final ok = await DzConfirm.show(
                      context,
                      title: 'Delete this challenge?',
                      message:
                          'All ${stats.doneCount} photos and notes in "${challenge.title}" will be removed from this device.',
                      confirmLabel: 'Delete',
                      destructive: true,
                    );

                    if (!ok) return;

                    navigator.pop();
                    await store.deleteChallenge(challenge.id);
                  },
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final p = GlassPalette.of(context);

    return DzCard(
      radius: 22,
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
      child: Column(
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: glassFont(
                size: 20,
                weight: FontWeight.w900,
                color: p.textPrimary,
                letterSpacing: -0.4,
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: glassFont(
              size: 11.5,
              weight: FontWeight.w700,
              color: p.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.day,
    required this.status,
    required this.photo,
    required this.colors,
    required this.onTap,
  });

  final int day;
  final DayStatus status;
  final String? photo;
  final ChallengeColors colors;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = GlassPalette.of(context);

    switch (status) {
      case DayStatus.done:
        return TapScale(
          onTap: onTap,
          hoverScale: 1.05,
          pressScale: 0.94,
          borderRadius: BorderRadius.circular(18),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (photo != null) PhotoImage(path: photo!, cacheWidth: 260),
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.transparent,
                        Colors.black.withValues(alpha: 0.5),
                      ],
                    ),
                  ),
                ),
                Positioned(
                  left: 8,
                  bottom: 6,
                  child: Text(
                    '$day',
                    style: glassFont(
                      size: 13,
                      weight: FontWeight.w900,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );

      case DayStatus.today:
        return TapScale(
          onTap: onTap,
          hoverScale: 1.05,
          pressScale: 0.94,
          borderRadius: BorderRadius.circular(18),
          child: Container(
            decoration: BoxDecoration(
              color: colors.start.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: colors.start, width: 2),
              boxShadow: [
                BoxShadow(
                  color: colors.start.withValues(alpha: 0.35),
                  blurRadius: 14,
                ),
              ],
            ),
            alignment: Alignment.center,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DzIcon(DzI.camera, size: 20, color: colors.start, stroke: 2),
                const SizedBox(height: 3),
                Text(
                  '$day',
                  style: glassFont(
                    size: 12.5,
                    weight: FontWeight.w900,
                    color: p.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        );

      case DayStatus.rest:
        return Container(
          decoration: BoxDecoration(
            color: colors.start.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: colors.start.withValues(alpha: 0.4)),
          ),
          alignment: Alignment.center,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DzIcon(DzI.moon, size: 17, color: colors.start, stroke: 2),
              const SizedBox(height: 3),
              Text(
                '$day',
                style: glassFont(
                  size: 12.5,
                  weight: FontWeight.w800,
                  color: p.textPrimary,
                ),
              ),
            ],
          ),
        );

      case DayStatus.missed:
        return TapScale(
          onTap: onTap,
          hoverScale: 1.05,
          pressScale: 0.94,
          borderRadius: BorderRadius.circular(18),
          child: Container(
          decoration: BoxDecoration(
            color: p.chipFill,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: p.chipBorder),
          ),
          alignment: Alignment.center,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DzIcon(
                DzI.plus,
                size: 16,
                color: p.textSecondary.withValues(alpha: 0.6),
              ),
              const SizedBox(height: 3),
              Text(
                '$day',
                style: glassFont(
                  size: 12.5,
                  weight: FontWeight.w700,
                  color: p.textSecondary.withValues(alpha: 0.7),
                ),
              ),
            ],
          ),
          ),
        );

      case DayStatus.upcoming:
        return Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: p.hairline, width: 1.4),
          ),
          alignment: Alignment.center,
          child: Text(
            '$day',
            style: glassFont(
              size: 14,
              weight: FontWeight.w700,
              color: p.textSecondary.withValues(alpha: 0.6),
            ),
          ),
        );
    }
  }
}


Future<void> _shareProgress(
  BuildContext context,
  Challenge challenge,
  ChallengeStats stats,
  ChallengeColors colors,
) async {
  final kind = await showDzSheet<String>(
    context,
    builder: (ctx) => _ShareSheet(canCompare: stats.checkIns.length >= 2),
  );

  if (kind == null || !context.mounted) return;

  DzToast.show(context, 'Making your image...', icon: DzI.photo);

  try {
    final File file = kind == 'collage'
        ? await ShareService.buildCollage(
            challenge,
            stats.checkIns,
            colors.start,
            colors.end,
          )
        : await ShareService.buildBeforeAfter(
            challenge,
            stats.checkIns.first,
            stats.checkIns.last,
            colors.start,
            colors.end,
          );

    await ShareService.share(file, '${challenge.emoji} ${challenge.title} on Daymark');
  } catch (_) {
    if (context.mounted) {
      DzToast.show(context, 'Could not make the image.', error: true);
    }
  }
}

class _ShareSheet extends StatelessWidget {
  const _ShareSheet({required this.canCompare});

  final bool canCompare;

  @override
  Widget build(BuildContext context) {
    final p = GlassPalette.of(context);

    Widget option(DzI icon, String title, String subtitle, String value, bool enabled) {
      return Opacity(
        opacity: enabled ? 1 : 0.4,
        child: DzCard(
          onTap: enabled ? () => Navigator.pop(context, value) : null,
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: p.textPrimary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(15),
                ),
                alignment: Alignment.center,
                child: DzIcon(icon, size: 23, color: p.textPrimary),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: glassFont(
                        size: 15.5,
                        weight: FontWeight.w800,
                        color: p.textPrimary,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: glassFont(
                        size: 12.5,
                        weight: FontWeight.w600,
                        color: p.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Share your progress',
          style: glassFont(
            size: 21,
            weight: FontWeight.w900,
            color: p.textPrimary,
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Make a picture and share it anywhere.',
          style: glassFont(size: 13.5, weight: FontWeight.w500, color: p.textSecondary),
        ),
        const SizedBox(height: 16),
        option(DzI.photo, 'Photo collage', 'Every day in one grid', 'collage', true),
        const SizedBox(height: 10),
        option(
          DzI.sparkle,
          'Before and after',
          canCompare ? 'Your first and latest photo' : 'Needs at least two photos',
          'before-after',
          canCompare,
        ),
      ],
    );
  }
}
