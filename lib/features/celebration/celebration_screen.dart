import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/elements/design_kit.dart';
import '../../core/elements/glass_kit.dart';
import '../../core/elements/icons.dart';
import '../../core/elements/painters.dart';
import '../../core/utils/haptics.dart';
import '../../data/repositories/daymark_store.dart';
import '../../services/streak_service.dart';

/// Shown when the last day's photo is saved.
class CelebrationScreen extends ConsumerStatefulWidget {
  const CelebrationScreen({
    super.key,
    required this.challengeId,
    this.title,
    this.message,
  });

  final String challengeId;

  /// A milestone title and message. Leave both empty for the big
  /// "challenge complete" celebration.
  final String? title;
  final String? message;

  @override
  ConsumerState<CelebrationScreen> createState() => _CelebrationScreenState();
}

class _CelebrationScreenState extends ConsumerState<CelebrationScreen>
    with TickerProviderStateMixin {
  late final AnimationController _confetti = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3600),
  );

  late final AnimationController _enter = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  List<ConfettiParticle> _particles = const [];

  @override
  void initState() {
    super.initState();

    _particles = buildConfetti(
      colors: [for (final c in ChallengeColors.all) c.start],
    );

    _enter.forward();
    _confetti.forward();
    Haptics.success();
  }

  @override
  void dispose() {
    _confetti.dispose();
    _enter.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = GlassPalette.of(context);
    final data = ref.watch(daymarkStoreProvider);
    final matches = data.challenges.where((c) => c.id == widget.challengeId);

    if (matches.isEmpty) {
      return const Scaffold(backgroundColor: Colors.transparent);
    }

    final challenge = matches.first;
    final stats = StreakService.compute(challenge, data.checkIns);
    final colors = ChallengeColors.of(challenge.colorIndex);

    final pop = CurvedAnimation(parent: _enter, curve: Curves.easeOutBack);
    final rise = CurvedAnimation(
      parent: _enter,
      curve: const Interval(0.35, 1, curve: Curves.easeOutCubic),
    );

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: GlassBackground(
        child: Stack(
          fit: StackFit.expand,
          children: [
            SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 460),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        ScaleTransition(
                          scale: pop,
                          child: DzRing(
                            flags: stats.doneFlags,
                            size: 220,
                            stroke: 12,
                            colors: colors.gradient,
                            child: Container(
                              width: 110,
                              height: 110,
                              decoration: BoxDecoration(
                                gradient: colors.linear,
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: colors.end.withValues(alpha: 0.4),
                                    blurRadius: 28,
                                    offset: const Offset(0, 12),
                                  ),
                                ],
                              ),
                              alignment: Alignment.center,
                              child: const DzIcon(
                                DzI.check,
                                size: 56,
                                color: Colors.white,
                                stroke: 3,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 28),
                        FadeTransition(
                          opacity: rise,
                          child: SlideTransition(
                            position: Tween<Offset>(
                              begin: const Offset(0, 0.12),
                              end: Offset.zero,
                            ).animate(rise),
                            child: Column(
                              children: [
                                Text(
                                  widget.title ?? 'Challenge complete!',
                                  textAlign: TextAlign.center,
                                  style: glassFont(
                                    size: 32,
                                    weight: FontWeight.w900,
                                    color: p.textPrimary,
                                    letterSpacing: -1,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  widget.message ??
                                      'You showed up ${stats.doneCount} of ${stats.total} days for "${challenge.title}".',
                                  textAlign: TextAlign.center,
                                  style: glassFont(
                                    size: 15,
                                    weight: FontWeight.w500,
                                    color: p.textSecondary,
                                    height: 1.5,
                                  ),
                                ),
                                const SizedBox(height: 18),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    DzBadge(
                                      label: '${stats.bestStreak} day best streak',
                                      icon: DzI.flame,
                                      color: p.warning,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 30),
                                if (widget.title != null)
                                  DzButton(
                                    label: 'Keep going',
                                    icon: DzI.flame,
                                    onTap: () => Navigator.of(context).pop(),
                                  )
                                else ...[
                                  DzButton(
                                    label: 'See my journey',
                                    icon: DzI.photo,
                                    onTap: () {
                                      ref
                                          .read(shellIndexProvider.notifier)
                                          .select(2);
                                      Navigator.of(
                                        context,
                                      ).popUntil((route) => route.isFirst);
                                    },
                                  ),
                                  const SizedBox(height: 8),
                                  DzButton(
                                    label: 'Done',
                                    kind: DzButtonKind.ghost,
                                    onTap: () => Navigator.of(
                                      context,
                                    ).popUntil((route) => route.isFirst),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            IgnorePointer(
              child: AnimatedBuilder(
                animation: _confetti,
                builder: (context, _) => CustomPaint(
                  size: Size.infinite,
                  painter: ConfettiPainter(
                    particles: _particles,
                    t: _confetti.value,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
