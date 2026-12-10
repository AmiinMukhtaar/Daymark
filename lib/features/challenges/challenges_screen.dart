import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/elements/design_kit.dart';
import '../../core/elements/glass_kit.dart';
import '../../core/elements/icons.dart';
import '../../core/elements/reveal.dart';
import '../../data/repositories/daymark_store.dart';
import '../../services/streak_service.dart';
import 'challenge_card.dart';
import 'challenge_detail_screen.dart';
import 'create_challenge_screen.dart';
import 'templates_screen.dart';

class ChallengesScreen extends ConsumerStatefulWidget {
  const ChallengesScreen({super.key});

  @override
  ConsumerState<ChallengesScreen> createState() => _ChallengesScreenState();
}

class _ChallengesScreenState extends ConsumerState<ChallengesScreen> {
  int _tab = 0;

  void _openCreate() =>
      Navigator.of(context).push(dzRoute(const CreateChallengeScreen()));

  @override
  Widget build(BuildContext context) {
    final p = GlassPalette.of(context);
    final data = ref.watch(daymarkStoreProvider);
    final now = DateTime.now();

    final all = [
      for (final c in data.challenges)
        StreakService.compute(c, data.checkIns, now: now),
    ]..sort((a, b) => b.challenge.createdAt.compareTo(a.challenge.createdAt));

    final active = all.where((s) => !s.finished).toList();
    final finished = all.where((s) => s.finished).toList();
    final shown = _tab == 0 ? active : finished;

    return DzScrollPage(
      builder: (context, layout) {
        const gap = 12.0;
        final columns = layout.columns();
        final cardWidth = (layout.contentWidth - gap * (columns - 1)) / columns;

        final cards = <Widget>[
          for (var i = 0; i < shown.length; i++)
            SizedBox(
              width: cardWidth,
              child: Reveal(
                key: ValueKey('card-${shown[i].challenge.id}'),
                index: i + 1,
                child: ChallengeCard(
                  stats: shown[i],
                  onTap: () => Navigator.of(context).push(
                    dzRoute(
                      ChallengeDetailScreen(
                        challengeId: shown[i].challenge.id,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          if (_tab == 0)
            SizedBox(
              width: cardWidth,
              child: Reveal(
                index: shown.length + 1,
                child: _NewChallengeCard(onTap: _openCreate),
              ),
            ),
        ];

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Reveal(
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Challenges',
                      style: glassFont(
                        size: 30,
                        weight: FontWeight.w900,
                        color: p.textPrimary,
                        letterSpacing: -1,
                      ),
                    ),
                  ),
                  DzIconButton(
                    icon: DzI.sparkle,
                    tooltip: 'Templates',
                    onTap: () => Navigator.of(context).push(
                      dzRoute(const TemplatesScreen()),
                    ),
                  ),
                  const SizedBox(width: 10),
                  DzIconButton(
                    icon: DzI.plus,
                    filled: true,
                    tooltip: 'New challenge',
                    onTap: _openCreate,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            Reveal(
              index: 1,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: DzSegmented(
                  labels: ['Active (${active.length})', 'Completed (${finished.length})'],
                  index: _tab,
                  onChanged: (i) => setState(() => _tab = i),
                ),
              ),
            ),
            const SizedBox(height: 20),
            if (shown.isEmpty && _tab == 1)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 48),
                child: Column(
                  children: [
                    DzIcon(DzI.sparkle, size: 34, color: p.textSecondary),
                    const SizedBox(height: 12),
                    Text(
                      'Finished challenges show up here.',
                      textAlign: TextAlign.center,
                      style: glassFont(
                        size: 14.5,
                        weight: FontWeight.w600,
                        color: p.textSecondary,
                      ),
                    ),
                  ],
                ),
              )
            else
              Wrap(spacing: gap, runSpacing: gap, children: cards),
          ],
        );
      },
    );
  }
}

class _NewChallengeCard extends StatelessWidget {
  const _NewChallengeCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = GlassPalette.of(context);

    return DzCard(
      onTap: onTap,
      radius: 28,
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          Container(
            width: 84,
            height: 84,
            decoration: BoxDecoration(
              color: p.textPrimary.withValues(alpha: 0.07),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: p.chipBorder),
            ),
            alignment: Alignment.center,
            child: DzIcon(DzI.plus, size: 30, color: p.textPrimary, stroke: 2),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'New challenge',
                  style: glassFont(
                    size: 17,
                    weight: FontWeight.w900,
                    color: p.textPrimary,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '7, 30 or any number of days',
                  style: glassFont(
                    size: 12.5,
                    weight: FontWeight.w600,
                    color: p.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          DzIcon(DzI.chevron, size: 22, color: p.textSecondary),
          const SizedBox(width: 12),
        ],
      ),
    );
  }
}
