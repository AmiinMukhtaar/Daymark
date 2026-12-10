import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/elements/design_kit.dart';
import '../../core/elements/glass_kit.dart';
import '../../core/elements/icons.dart';
import '../../core/elements/photo_image.dart';
import '../../core/elements/reveal.dart';
import '../../core/utils/date_utils.dart';
import '../../data/database/local_database.dart';
import '../../data/repositories/daymark_store.dart';
import '../../services/streak_service.dart';
import '../capture/capture_cta.dart';
import '../capture/capture_flow.dart';
import '../challenges/challenge_detail_screen.dart';
import '../challenges/create_challenge_screen.dart';
import '../challenges/photo_viewer_screen.dart';
import '../challenges/templates_screen.dart';

class TodayScreen extends ConsumerStatefulWidget {
  const TodayScreen({super.key});

  @override
  ConsumerState<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends ConsumerState<TodayScreen> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();

    // Rebuild every minute so a new day is picked up without a restart.
    _timer = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _openCreate([ChallengePreset? preset]) {
    Navigator.of(context).push(dzRoute(CreateChallengeScreen(preset: preset)));
  }

  void _openDetail(String id) {
    Navigator.of(context).push(dzRoute(ChallengeDetailScreen(challengeId: id)));
  }

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(daymarkStoreProvider);
    final now = DateTime.now();

    final all = [
      for (final c in data.challenges)
        StreakService.compute(c, data.checkIns, now: now),
    ];

    // Challenges waiting for a photo come first.
    final active = all.where((s) => !s.finished).toList()
      ..sort((a, b) {
        final pa = a.canCapture ? 0 : 1;
        final pb = b.canCapture ? 0 : 1;
        if (pa != pb) return pa - pb;
        return a.challenge.createdAt.compareTo(b.challenge.createdAt);
      });

    final streak = active.fold<int>(0, (m, s) => math.max(m, s.currentStreak));

    return DzScrollPage(
      builder: (context, layout) {
        final header = Reveal(
          child: _Header(now: now, streak: streak, onAdd: _openCreate),
        );

        if (all.isEmpty) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              header,
              const SizedBox(height: 18),
              Reveal(
                index: 1,
                child: _EmptyToday(onCreate: (preset) => _openCreate(preset)),
              ),
            ],
          );
        }

        final hero = Reveal(
          index: 1,
          child: active.isEmpty
              ? _AllDoneCard(onCreate: _openCreate)
              : _HeroCard(
                  stats: active.first,
                  onOpen: () => _openDetail(active.first.challenge.id),
                ),
        );

        final others = active.skip(1).toList();

        final rail = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (others.isNotEmpty) ...[
              const DzSectionHeader(title: 'Also today'),
              const SizedBox(height: 14),
              for (var i = 0; i < others.length; i++) ...[
                Reveal(
                  index: 2 + i,
                  child: _MiniRow(
                    stats: others[i],
                    onTap: () => _openDetail(others[i].challenge.id),
                  ),
                ),
                const SizedBox(height: 12),
              ],
              const SizedBox(height: 14),
            ],
            if (data.checkIns.isNotEmpty) ...[
              const DzSectionHeader(title: 'Recent moments'),
              const SizedBox(height: 14),
              Reveal(index: 5, child: _RecentPhotos(data: data)),
            ],
          ],
        );

        if (layout.isExpanded) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              header,
              const SizedBox(height: 22),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 6, child: hero),
                  const SizedBox(width: 24),
                  Expanded(flex: 5, child: rail),
                ],
              ),
            ],
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            header,
            const SizedBox(height: 20),
            hero,
            const SizedBox(height: 28),
            rail,
          ],
        );
      },
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.now, required this.streak, required this.onAdd});

  final DateTime now;
  final int streak;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final p = GlassPalette.of(context);

    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                longDate(now),
                style: glassFont(
                  size: 13,
                  weight: FontWeight.w700,
                  color: p.textSecondary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                greetingFor(now),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: glassFont(
                  size: 30,
                  weight: FontWeight.w900,
                  color: p.textPrimary,
                  letterSpacing: -1,
                ),
              ),
            ],
          ),
        ),
        if (streak > 0) ...[
          DzBadge(label: '$streak', icon: DzI.flame, color: p.warning),
          const SizedBox(width: 10),
        ],
        DzIconButton(
          icon: DzI.plus,
          filled: true,
          tooltip: 'New challenge',
          onTap: onAdd,
        ),
      ],
    );
  }
}

// Hero

class _HeroCard extends StatelessWidget {
  const _HeroCard({required this.stats, required this.onOpen});

  final ChallengeStats stats;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final p = GlassPalette.of(context);
    final c = stats.challenge;
    final colors = ChallengeColors.of(c.colorIndex);

    final ring = DzRing(
      flags: stats.doneFlags,
      size: 210,
      stroke: 11,
      colors: colors.gradient,
      currentIndex: stats.todayIndex,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '${stats.doneCount}',
            style: glassFont(
              size: 56,
              weight: FontWeight.w900,
              color: p.textPrimary,
              letterSpacing: -2,
              height: 1,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'of ${c.totalDays} days',
            style: glassFont(
              size: 13,
              weight: FontWeight.w700,
              color: p.textSecondary,
            ),
          ),
        ],
      ),
    );

    return GlassContainer(
      radius: 34,
      tint: colors.start,
      padding: const EdgeInsets.all(22),
      child: LayoutBuilder(
        builder: (context, box) {
          final wide = box.maxWidth >= 560;
          final align = wide ? CrossAxisAlignment.start : CrossAxisAlignment.center;
          final textAlign = wide ? TextAlign.start : TextAlign.center;

          final details = Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: align,
            children: [
              Row(
                mainAxisSize: wide ? MainAxisSize.max : MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(
                      '${c.emoji}  ${c.title}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: textAlign,
                      style: glassFont(
                        size: 22,
                        weight: FontWeight.w900,
                        color: p.textPrimary,
                        letterSpacing: -0.5,
                        height: 1.15,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                stats.started
                    ? 'Day ${stats.dayNumber} of ${c.totalDays}'
                        '${stats.currentStreak > 0 ? ' · ${stats.currentStreak} day streak' : ''}'
                    : 'Starts ${shortDate(c.startDate)}',
                textAlign: textAlign,
                style: glassFont(
                  size: 13.5,
                  weight: FontWeight.w600,
                  color: p.textSecondary,
                ),
              ),
              const SizedBox(height: 20),
              _WeekStrip(stats: stats, colors: colors),
              const SizedBox(height: 20),
              SizedBox(width: double.infinity, child: CaptureCta(stats: stats)),
              const SizedBox(height: 10),
              Align(
                alignment: wide ? Alignment.centerLeft : Alignment.center,
                child: DzButton(
                  label: 'Open details',
                  kind: DzButtonKind.ghost,
                  height: 40,
                  expand: false,
                  onTap: onOpen,
                ),
              ),
            ],
          );

          if (wide) {
            return Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                ring,
                const SizedBox(width: 28),
                Expanded(child: details),
              ],
            );
          }

          return Column(children: [ring, const SizedBox(height: 22), details]);
        },
      ),
    );
  }
}

class _WeekStrip extends StatelessWidget {
  const _WeekStrip({required this.stats, required this.colors});

  final ChallengeStats stats;
  final ChallengeColors colors;

  @override
  Widget build(BuildContext context) {
    final total = stats.total;
    final count = math.min(7, total);
    final current = math.min(math.max(stats.rawDay, 1), total);

    // A window of up to 7 days with today near the middle.
    final first = math.min(math.max(current - 3, 1), total - count + 1);

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        for (var i = 0; i < count; i++)
          _DayDot(
            day: first + i,
            status: stats.statusOf(first + i),
            colors: colors,
            order: i,
          ),
      ],
    );
  }
}

class _DayDot extends StatelessWidget {
  const _DayDot({
    required this.day,
    required this.status,
    required this.colors,
    required this.order,
  });

  final int day;
  final DayStatus status;
  final ChallengeColors colors;
  final int order;

  @override
  Widget build(BuildContext context) {
    final p = GlassPalette.of(context);

    final Widget dot;

    switch (status) {
      case DayStatus.done:
        dot = Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            gradient: colors.linear,
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          child: const DzIcon(
            DzI.check,
            size: 17,
            color: Colors.white,
            stroke: 2.5,
          ),
        );
        break;
      case DayStatus.today:
        dot = Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: colors.start, width: 2.2),
            boxShadow: [
              BoxShadow(
                color: colors.start.withValues(alpha: 0.4),
                blurRadius: 12,
              ),
            ],
          ),
          alignment: Alignment.center,
          child: Text(
            '$day',
            style: glassFont(
              size: 12.5,
              weight: FontWeight.w900,
              color: p.textPrimary,
            ),
          ),
        );
        break;
      case DayStatus.rest:
        dot = Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: colors.start.withValues(alpha: 0.16),
            shape: BoxShape.circle,
            border: Border.all(
              color: colors.start.withValues(alpha: 0.5),
              width: 1.6,
            ),
          ),
          alignment: Alignment.center,
          child: DzIcon(DzI.moon, size: 16, color: colors.start, stroke: 2),
        );
        break;
      case DayStatus.missed:
        dot = Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(color: p.chipFill, shape: BoxShape.circle),
          alignment: Alignment.center,
          child: DzIcon(
            DzI.close,
            size: 14,
            color: p.textSecondary.withValues(alpha: 0.6),
          ),
        );
        break;
      case DayStatus.upcoming:
        dot = Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: p.hairline, width: 1.6),
          ),
          alignment: Alignment.center,
          child: Text(
            '$day',
            style: glassFont(
              size: 12,
              weight: FontWeight.w700,
              color: p.textSecondary.withValues(alpha: 0.7),
            ),
          ),
        );
        break;
    }

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0.6, end: 1),
      duration: Duration(milliseconds: 380 + order * 45),
      curve: Curves.easeOutBack,
      builder: (context, scale, child) =>
          Transform.scale(scale: scale, child: child),
      child: dot,
    );
  }
}

// Other challenges

class _MiniRow extends StatelessWidget {
  const _MiniRow({required this.stats, required this.onTap});

  final ChallengeStats stats;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = GlassPalette.of(context);
    final c = stats.challenge;
    final colors = ChallengeColors.of(c.colorIndex);

    return DzCard(
      onTap: onTap,
      radius: 26,
      child: Row(
        children: [
          DzRing(
            flags: stats.doneFlags,
            size: 58,
            stroke: 6,
            colors: colors.gradient,
            currentIndex: stats.todayIndex,
            child: Text(c.emoji, style: const TextStyle(fontSize: 21)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  c.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: glassFont(
                    size: 15.5,
                    weight: FontWeight.w800,
                    color: p.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  !stats.started
                      ? 'Starts ${shortDate(c.startDate)}'
                      : stats.doneToday
                      ? 'Done today'
                      : 'Day ${stats.dayNumber} of ${c.totalDays}',
                  style: glassFont(
                    size: 12.5,
                    weight: FontWeight.w600,
                    color: stats.doneToday ? p.success : p.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Consumer(
            builder: (context, ref, _) {
              if (stats.canCapture) {
                return DzIconButton(
                  icon: DzI.camera,
                  filled: true,
                  tooltip: "Take today's photo",
                  onTap: () => CaptureFlow.start(context, ref, c),
                );
              }

              if (stats.doneToday) {
                return Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: p.success.withValues(alpha: 0.14),
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: DzIcon(DzI.check, size: 22, color: p.success, stroke: 2.4),
                );
              }

              return DzIcon(DzI.chevron, size: 22, color: p.textSecondary);
            },
          ),
        ],
      ),
    );
  }
}

class _RecentPhotos extends StatelessWidget {
  const _RecentPhotos({required this.data});

  final DaymarkData data;

  @override
  Widget build(BuildContext context) {
    final items = [...data.checkIns]
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final recent = items.take(10).toList();

    return SizedBox(
      height: 172,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: recent.length,
        separatorBuilder: (_, _) => const SizedBox(width: 12),
        itemBuilder: (context, i) {
          final item = recent[i];
          final owner = data.challenges.where((c) => c.id == item.challengeId);
          final emoji = owner.isEmpty ? '' : owner.first.emoji;

          return TapScale(
            onTap: () => Navigator.of(context).push(
              dzRoute(
                PhotoViewerScreen(
                  challengeId: item.challengeId,
                  initialDay: item.dayNumber,
                ),
              ),
            ),
            hoverScale: 1.03,
            pressScale: 0.95,
            borderRadius: BorderRadius.circular(24),
            child: SizedBox(
              width: 124,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    PhotoImage(path: item.photo, cacheWidth: 360),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.transparent,
                            Colors.black.withValues(alpha: 0.55),
                          ],
                        ),
                      ),
                    ),
                    Positioned(
                      left: 12,
                      bottom: 10,
                      child: Text(
                        '$emoji Day ${item.dayNumber}',
                        style: glassFont(
                          size: 12.5,
                          weight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

// Empty and all-done states

class _AllDoneCard extends StatelessWidget {
  const _AllDoneCard({required this.onCreate});

  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    final p = GlassPalette.of(context);

    return DzCard(
      elevated: true,
      radius: 34,
      padding: const EdgeInsets.fromLTRB(24, 30, 24, 24),
      child: Column(
        children: [
          DzIcon(DzI.sparkle, size: 38, color: p.textPrimary),
          const SizedBox(height: 14),
          Text(
            'All caught up',
            style: glassFont(
              size: 24,
              weight: FontWeight.w900,
              color: p.textPrimary,
              letterSpacing: -0.6,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'No active challenges right now. Start a new one whenever you are ready.',
            textAlign: TextAlign.center,
            style: glassFont(
              size: 14,
              weight: FontWeight.w500,
              color: p.textSecondary,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 22),
          DzButton(label: 'New challenge', icon: DzI.plus, onTap: onCreate),
        ],
      ),
    );
  }
}

class _EmptyToday extends StatelessWidget {
  const _EmptyToday({required this.onCreate});

  final ValueChanged<ChallengePreset?> onCreate;

  @override
  Widget build(BuildContext context) {
    final p = GlassPalette.of(context);

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const DzEmptyArt(),
            const SizedBox(height: 8),
            Text(
              'Start your first challenge',
              textAlign: TextAlign.center,
              style: glassFont(
                size: 28,
                weight: FontWeight.w900,
                color: p.textPrimary,
                letterSpacing: -0.9,
                height: 1.1,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Pick a routine, take one photo a day, and watch the days add up. Daymark reminds you every day.',
              textAlign: TextAlign.center,
              style: glassFont(
                size: 14.5,
                weight: FontWeight.w500,
                color: p.textSecondary,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 24),
            DzButton(
              label: 'Create a challenge',
              icon: DzI.plus,
              onTap: () => onCreate(null),
            ),
            const SizedBox(height: 28),
            const DzLabel('Quick start'),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final preset in kChallengePresets)
                  DzChip(
                    label: preset.title,
                    emoji: preset.emoji,
                    selected: false,
                    onTap: () => onCreate(preset),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            DzButton(
              label: 'Browse all templates',
              icon: DzI.sparkle,
              kind: DzButtonKind.secondary,
              onTap: () => Navigator.of(context).push(
                dzRoute(const TemplatesScreen()),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
