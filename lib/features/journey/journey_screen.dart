import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/elements/design_kit.dart';
import '../../core/elements/glass_kit.dart';
import '../../core/elements/icons.dart';
import '../../core/elements/photo_image.dart';
import '../../core/elements/reveal.dart';
import '../../data/models/check_in.dart';
import '../../data/repositories/daymark_store.dart';
import '../challenges/photo_viewer_screen.dart';
import '../stats/stats_screen.dart';
import 'before_after_slider.dart';
import 'timelapse_player.dart';

class JourneyScreen extends ConsumerStatefulWidget {
  const JourneyScreen({super.key});

  @override
  ConsumerState<JourneyScreen> createState() => _JourneyScreenState();
}

class _JourneyScreenState extends ConsumerState<JourneyScreen> {
  String? _selected;

  @override
  Widget build(BuildContext context) {
    final p = GlassPalette.of(context);
    final data = ref.watch(daymarkStoreProvider);

    final withPhotos = data.challenges
        .where((c) => data.checkIns.any((x) => x.challengeId == c.id))
        .toList();

    final header = Reveal(
      child: Row(
        children: [
          Expanded(
            child: Text(
              'Journey',
              style: glassFont(
                size: 30,
                weight: FontWeight.w900,
                color: p.textPrimary,
                letterSpacing: -1,
              ),
            ),
          ),
          DzIconButton(
            icon: DzI.chart,
            tooltip: 'Stats',
            onTap: () => Navigator.of(context).push(
              dzRoute(const StatsScreen()),
            ),
          ),
        ],
      ),
    );

    if (withPhotos.isEmpty) {
      return DzScrollPage(
        builder: (context, layout) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            header,
            const SizedBox(height: 24),
            Reveal(
              index: 1,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const DzEmptyArt(),
                      const SizedBox(height: 8),
                      Text(
                        'Your story starts with one photo',
                        textAlign: TextAlign.center,
                        style: glassFont(
                          size: 24,
                          weight: FontWeight.w900,
                          color: p.textPrimary,
                          letterSpacing: -0.7,
                          height: 1.15,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Take your first daily photo and this page fills with a time-lapse, a before and after, and a wall of every day.',
                        textAlign: TextAlign.center,
                        style: glassFont(
                          size: 14.5,
                          weight: FontWeight.w500,
                          color: p.textSecondary,
                          height: 1.5,
                        ),
                      ),
                      const SizedBox(height: 22),
                      DzButton(
                        label: 'Go to Today',
                        onTap: () =>
                            ref.read(shellIndexProvider.notifier).select(0),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    final selected = withPhotos.firstWhere(
      (c) => c.id == _selected,
      orElse: () => withPhotos.first,
    );

    final items = data.checkIns
        .where((c) => c.challengeId == selected.id)
        .toList()
      ..sort((a, b) => a.dayNumber.compareTo(b.dayNumber));

    return DzScrollPage(
      builder: (context, layout) {
        final timelapse = _Section(
          title: 'Time-lapse',
          child: TimelapsePlayer(
            key: ValueKey('tl-${selected.id}-${items.length}'),
            photos: [for (final i in items) i.photo],
            labels: [for (final i in items) 'Day ${i.dayNumber}'],
          ),
        );

        final compare = _Section(
          title: 'Before and after',
          child: items.length < 2
              ? const _NeedMore()
              : BeforeAfterSlider(
                  key: ValueKey('ba-${selected.id}-${items.length}'),
                  before: items.first.photo,
                  after: items.last.photo,
                  beforeLabel: 'Day ${items.first.dayNumber}',
                  afterLabel: 'Day ${items.last.dayNumber}',
                ),
        );

        final media = layout.size == DzSize.compact
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Reveal(index: 2, child: timelapse),
                  const SizedBox(height: 26),
                  Reveal(index: 3, child: compare),
                ],
              )
            : Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: Reveal(index: 2, child: timelapse)),
                  const SizedBox(width: 24),
                  Expanded(child: Reveal(index: 3, child: compare)),
                ],
              );

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            header,
            const SizedBox(height: 16),
            if (withPhotos.length > 1) ...[
              Reveal(
                index: 1,
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  child: Row(
                    children: [
                      for (final c in withPhotos) ...[
                        DzChip(
                          label: c.title,
                          emoji: c.emoji,
                          selected: c.id == selected.id,
                          onTap: () => setState(() => _selected = c.id),
                        ),
                        const SizedBox(width: 10),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
            ],
            media,
            const SizedBox(height: 30),
            Reveal(
              index: 4,
              child: _Wall(challengeId: selected.id, items: items),
            ),
          ],
        );
      },
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DzSectionHeader(title: title),
        const SizedBox(height: 14),
        child,
      ],
    );
  }
}

class _NeedMore extends StatelessWidget {
  const _NeedMore();

  @override
  Widget build(BuildContext context) {
    final p = GlassPalette.of(context);

    return AspectRatio(
      aspectRatio: 3 / 4,
      child: DzCard(
        radius: 30,
        child: Center(
          child: Text(
            'Take at least two photos\nto compare your progress.',
            textAlign: TextAlign.center,
            style: glassFont(
              size: 14.5,
              weight: FontWeight.w600,
              color: p.textSecondary,
              height: 1.45,
            ),
          ),
        ),
      ),
    );
  }
}

class _Wall extends StatelessWidget {
  const _Wall({required this.challengeId, required this.items});

  final String challengeId;
  final List<CheckIn> items;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DzSectionHeader(title: 'Every day', subtitle: '${items.length} photos'),
        const SizedBox(height: 14),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: items.length,
          gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: 160,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 0.78,
          ),
          itemBuilder: (context, i) {
            final item = items[i];

            return TapScale(
              onTap: () => Navigator.of(context).push(
                dzRoute(
                  PhotoViewerScreen(
                    challengeId: challengeId,
                    initialDay: item.dayNumber,
                  ),
                ),
              ),
              hoverScale: 1.04,
              pressScale: 0.95,
              borderRadius: BorderRadius.circular(20),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    PhotoImage(path: item.photo, cacheWidth: 320),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.center,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.transparent,
                            Colors.black.withValues(alpha: 0.5),
                          ],
                        ),
                      ),
                    ),
                    Positioned(
                      left: 10,
                      bottom: 8,
                      child: Text(
                        'Day ${item.dayNumber}',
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
            );
          },
        ),
      ],
    );
  }
}
