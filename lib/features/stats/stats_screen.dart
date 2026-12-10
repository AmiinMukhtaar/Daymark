import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/elements/design_kit.dart';
import '../../core/elements/glass_kit.dart';
import '../../core/elements/mood_picker.dart';
import '../../core/elements/reveal.dart';
import '../../core/utils/date_utils.dart';
import '../../data/models/check_in.dart';
import '../../data/repositories/daymark_store.dart';
import '../../services/streak_service.dart';

/// Numbers and patterns across all challenges, or one at a time.
class StatsScreen extends ConsumerStatefulWidget {
  const StatsScreen({super.key});

  @override
  ConsumerState<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends ConsumerState<StatsScreen> {
  String? _selected; // null = all challenges

  static const List<String> _weekdays = [
    'Mondays',
    'Tuesdays',
    'Wednesdays',
    'Thursdays',
    'Fridays',
    'Saturdays',
    'Sundays',
  ];

  @override
  Widget build(BuildContext context) {
    final p = GlassPalette.of(context);
    final data = ref.watch(daymarkStoreProvider);
    final now = DateTime.now();

    final challenges = _selected == null
        ? data.challenges
        : data.challenges.where((c) => c.id == _selected).toList();

    final ids = challenges.map((c) => c.id).toSet();
    final checkIns = data.checkIns.where((c) => ids.contains(c.challengeId)).toList();

    final stats = [
      for (final c in challenges) StreakService.compute(c, data.checkIns, now: now),
    ];

    var bestStreak = 0;
    var covered = 0;
    var elapsed = 0;
    for (final s in stats) {
      if (s.bestStreak > bestStreak) bestStreak = s.bestStreak;
      covered += s.doneCount + s.restSet.length;
      elapsed += s.rawDay < 1 ? 0 : (s.rawDay > s.total ? s.total : s.rawDay);
    }
    final int rate = elapsed == 0
        ? 0
        : (covered * 100 / elapsed).round().clamp(0, 100).toInt();

    final moods = checkIns.where((c) => c.mood != null).map((c) => c.mood!).toList();
    final avgMood = moods.isEmpty
        ? null
        : (moods.reduce((a, b) => a + b) / moods.length)
              .round()
              .clamp(1, 5)
              .toInt();

    // Photos per weekday.
    final perWeekday = List<int>.filled(7, 0);
    for (final c in checkIns) {
      perWeekday[c.date.weekday - 1]++;
    }
    var bestDay = -1;
    var bestCount = 0;
    for (var i = 0; i < 7; i++) {
      if (perWeekday[i] > bestCount) {
        bestCount = perWeekday[i];
        bestDay = i;
      }
    }

    return DzSubPage(
      title: 'Stats',
      builder: (context, layout) {
        final tiles = [
          _Tile(label: 'Photos', value: '${checkIns.length}'),
          _Tile(label: 'Best streak', value: '$bestStreak'),
          _Tile(label: 'Completion', value: '$rate%'),
          _Tile(
            label: 'Average mood',
            value: avgMood == null ? '-' : moodEmoji(avgMood)!,
          ),
        ];

        final tileRow = layout.isCompact
            ? Column(
                children: [
                  Row(
                    children: [
                      Expanded(child: tiles[0]),
                      const SizedBox(width: 12),
                      Expanded(child: tiles[1]),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(child: tiles[2]),
                      const SizedBox(width: 12),
                      Expanded(child: tiles[3]),
                    ],
                  ),
                ],
              )
            : Row(
                children: [
                  for (var i = 0; i < tiles.length; i++) ...[
                    if (i > 0) const SizedBox(width: 12),
                    Expanded(child: tiles[i]),
                  ],
                ],
              );

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (data.challenges.length > 1) ...[
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                child: Row(
                  children: [
                    DzChip(
                      label: 'All',
                      selected: _selected == null,
                      onTap: () => setState(() => _selected = null),
                    ),
                    for (final c in data.challenges) ...[
                      const SizedBox(width: 8),
                      DzChip(
                        label: c.title,
                        emoji: c.emoji,
                        selected: _selected == c.id,
                        onTap: () => setState(() => _selected = c.id),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 18),
            ],
            Reveal(child: tileRow),
            const SizedBox(height: 22),
            Reveal(
              index: 1,
              child: _Section(
                title: 'Last 14 weeks',
                subtitle: bestDay < 0
                    ? 'Take a few photos to see your pattern.'
                    : 'You show up most on ${_weekdays[bestDay]}.',
                child: _Heatmap(checkIns: checkIns, now: now),
              ),
            ),
            const SizedBox(height: 16),
            Reveal(
              index: 2,
              child: _Section(
                title: 'Photos per week',
                subtitle: 'The last 8 weeks',
                child: _WeekBars(checkIns: checkIns, now: now),
              ),
            ),
            const SizedBox(height: 16),
            Reveal(
              index: 3,
              child: _Section(
                title: 'By weekday',
                subtitle: 'Which days you are most consistent',
                child: _WeekdayBars(counts: perWeekday, best: bestDay),
              ),
            ),
            if (checkIns.isEmpty) ...[
              const SizedBox(height: 24),
              Text(
                'Your stats fill in as you add photos.',
                textAlign: TextAlign.center,
                style: glassFont(
                  size: 13.5,
                  weight: FontWeight.w600,
                  color: p.textSecondary,
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final p = GlassPalette.of(context);

    return DzCard(
      radius: 24,
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: glassFont(
              size: 28,
              weight: FontWeight.w900,
              color: p.textPrimary,
              letterSpacing: -1,
              height: 1.1,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: glassFont(
              size: 12.5,
              weight: FontWeight.w700,
              color: p.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.subtitle, required this.child});

  final String title;
  final String subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final p = GlassPalette.of(context);

    return DzCard(
      radius: 28,
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title,
            style: glassFont(
              size: 17,
              weight: FontWeight.w900,
              color: p.textPrimary,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: glassFont(
              size: 12.5,
              weight: FontWeight.w500,
              color: p.textSecondary,
            ),
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }
}

/// One small square per day over the last 14 weeks, brighter for more photos.
class _Heatmap extends StatelessWidget {
  const _Heatmap({required this.checkIns, required this.now});

  final List<CheckIn> checkIns;
  final DateTime now;

  static const int weeks = 14;

  @override
  Widget build(BuildContext context) {
    final p = GlassPalette.of(context);
    final accent = ChallengeColors.of(0).start;

    final counts = <int, int>{};
    for (final c in checkIns) {
      final key = dateOnly(c.date).millisecondsSinceEpoch;
      counts[key] = (counts[key] ?? 0) + 1;
    }

    return LayoutBuilder(
      builder: (context, box) {
        const gap = 4.0;
        final cell = (box.maxWidth - gap * (weeks - 1)) / weeks;

        return SizedBox(
          height: cell * 7 + gap * 6,
          child: CustomPaint(
            size: Size(box.maxWidth, cell * 7 + gap * 6),
            painter: _HeatmapPainter(
              counts: counts,
              today: dateOnly(now),
              accent: accent,
              empty: p.textPrimary.withValues(alpha: p.isDark ? 0.1 : 0.07),
              cell: cell,
              gap: gap,
            ),
          ),
        );
      },
    );
  }
}

class _HeatmapPainter extends CustomPainter {
  const _HeatmapPainter({
    required this.counts,
    required this.today,
    required this.accent,
    required this.empty,
    required this.cell,
    required this.gap,
  });

  final Map<int, int> counts;
  final DateTime today;
  final Color accent;
  final Color empty;
  final double cell;
  final double gap;

  @override
  void paint(Canvas canvas, Size size) {
    final monday = addDays(today, -(today.weekday - 1));
    final first = addDays(monday, -7 * (_Heatmap.weeks - 1));

    for (var col = 0; col < _Heatmap.weeks; col++) {
      for (var row = 0; row < 7; row++) {
        final date = addDays(first, col * 7 + row);
        if (date.isAfter(today)) continue;

        final n = counts[date.millisecondsSinceEpoch] ?? 0;
        final color = n == 0
            ? empty
            : accent.withValues(alpha: n == 1 ? 0.5 : (n == 2 ? 0.75 : 1));

        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(col * (cell + gap), row * (cell + gap), cell, cell),
            Radius.circular(cell * 0.3),
          ),
          Paint()..color = color,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_HeatmapPainter old) =>
      old.counts != counts || old.today != today || old.empty != empty;
}

class _WeekBars extends StatelessWidget {
  const _WeekBars({required this.checkIns, required this.now});

  final List<CheckIn> checkIns;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final p = GlassPalette.of(context);
    final today = dateOnly(now);
    final monday = addDays(today, -(today.weekday - 1));

    final values = List<int>.filled(8, 0);
    for (final c in checkIns) {
      final dateMonday = addDays(c.date, -(c.date.weekday - 1));
      final age = daysBetween(dateMonday, monday) ~/ 7;
      if (age >= 0 && age < 8) values[7 - age]++;
    }

    final maxV = values.fold<int>(1, (m, v) => v > m ? v : m);

    return SizedBox(
      height: 130,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < 8; i++) ...[
            if (i > 0) const SizedBox(width: 8),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text(
                    values[i] == 0 ? '' : '${values[i]}',
                    style: glassFont(
                      size: 11.5,
                      weight: FontWeight.w800,
                      color: p.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  TweenAnimationBuilder<double>(
                    tween: Tween<double>(begin: 0, end: values[i] / maxV),
                    duration: const Duration(milliseconds: 700),
                    curve: Curves.easeOutCubic,
                    builder: (context, t, _) => Container(
                      height: 6 + 84 * t,
                      decoration: BoxDecoration(
                        gradient: i == 7 ? ChallengeColors.of(0).linear : null,
                        color: i == 7
                            ? null
                            : p.textPrimary.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    i == 7 ? 'Now' : '-${7 - i}w',
                    style: glassFont(
                      size: 11,
                      weight: FontWeight.w700,
                      color: p.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _WeekdayBars extends StatelessWidget {
  const _WeekdayBars({required this.counts, required this.best});

  final List<int> counts;
  final int best;

  @override
  Widget build(BuildContext context) {
    final p = GlassPalette.of(context);
    const names = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    final maxV = counts.fold<int>(1, (m, v) => v > m ? v : m);

    return Row(
      children: [
        for (var i = 0; i < 7; i++) ...[
          if (i > 0) const SizedBox(width: 8),
          Expanded(
            child: Column(
              children: [
                SizedBox(
                  height: 90,
                  child: Align(
                    alignment: Alignment.bottomCenter,
                    child: TweenAnimationBuilder<double>(
                      tween: Tween<double>(begin: 0, end: counts[i] / maxV),
                      duration: const Duration(milliseconds: 700),
                      curve: Curves.easeOutCubic,
                      builder: (context, t, _) => Container(
                        height: 8 + 82 * t,
                        decoration: BoxDecoration(
                          gradient: i == best ? ChallengeColors.of(1).linear : null,
                          color: i == best
                              ? null
                              : p.textPrimary.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  names[i],
                  style: glassFont(
                    size: 12,
                    weight: FontWeight.w800,
                    color: i == best ? p.textPrimary : p.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
