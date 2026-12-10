import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/elements/design_kit.dart';
import '../../core/elements/glass_kit.dart';
import '../../core/elements/icons.dart';
import '../../core/utils/haptics.dart';
import '../../data/models/challenge.dart';
import '../../data/repositories/daymark_store.dart';
import '../../services/streak_service.dart';
import '../capture/capture_flow.dart';
import '../challenges/challenges_screen.dart';
import '../challenges/create_challenge_screen.dart';
import '../journey/journey_screen.dart';
import '../settings/settings_screen.dart';
import '../today/today_screen.dart';

class _Tab {
  const _Tab(this.label, this.icon);

  final String label;
  final DzI icon;
}

class MainShell extends ConsumerStatefulWidget {
  const MainShell({super.key});

  @override
  ConsumerState<MainShell> createState() => _MainShellState();
}

class _MainShellState extends ConsumerState<MainShell> {
  static const List<_Tab> _tabs = [
    _Tab('Today', DzI.sun),
    _Tab('Challenges', DzI.target),
    _Tab('Journey', DzI.photo),
    _Tab('Settings', DzI.settings),
  ];

  static const List<Widget> _pages = [
    TodayScreen(),
    ChallengesScreen(),
    JourneyScreen(),
    SettingsScreen(),
  ];

  void _select(int i) {
    ref.read(shellIndexProvider.notifier).select(i);
  }

  Future<void> _capture() async {
    final data = ref.read(daymarkStoreProvider);

    final active = [
      for (final c in data.challenges)
        StreakService.compute(c, data.checkIns),
    ].where((s) => !s.finished).toList();

    if (active.isEmpty) {
      Navigator.of(context).push(dzRoute(const CreateChallengeScreen()));
      return;
    }

    final pending = active.where((s) => s.canCapture).toList();

    if (pending.isEmpty) {
      DzToast.show(
        context,
        "You're done for today. See you tomorrow!",
        icon: DzI.sparkle,
      );
      return;
    }

    if (pending.length == 1) {
      await CaptureFlow.start(context, ref, pending.first.challenge);
      return;
    }

    final chosen = await showDzSheet<Challenge>(
      context,
      builder: (ctx) => _PickChallengeSheet(options: pending),
    );

    if (chosen != null && mounted) {
      await CaptureFlow.start(context, ref, chosen);
    }
  }

  @override
  Widget build(BuildContext context) {
    final index = ref.watch(shellIndexProvider);
    final data = ref.watch(daymarkStoreProvider);

    final pending = data.challenges.any(
      (c) => StreakService.compute(c, data.checkIns).canCapture,
    );

    final content = AnimatedSwitcher(
      duration: const Duration(milliseconds: 320),
      switchInCurve: Curves.easeOutCubic,
      // Fill the whole area and start at the top. The default centres the
      // page, which pushed short pages (few challenges) to the middle.
      layoutBuilder: (currentChild, previousChildren) => Stack(
        fit: StackFit.expand,
        alignment: Alignment.topCenter,
        children: [
          ...previousChildren,
          if (currentChild != null) currentChild,
        ],
      ),
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.02),
            end: Offset.zero,
          ).animate(animation),
          child: child,
        ),
      ),
      child: KeyedSubtree(key: ValueKey(index), child: _pages[index]),
    );

    return Scaffold(
      backgroundColor: Colors.transparent,
      extendBody: true,
      body: GlassBackground(
        child: LayoutBuilder(
          builder: (context, box) {
            final wide = box.maxWidth >= 900;

            if (wide) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 0, 16),
                      child: _SideRail(
                        tabs: _tabs,
                        index: index,
                        pulse: pending,
                        onSelect: _select,
                        onCapture: _capture,
                      ),
                    ),
                  ),
                  Expanded(child: content),
                ],
              );
            }

            return Stack(
              children: [
                Positioned.fill(child: content),
                Align(
                  alignment: Alignment.bottomCenter,
                  child: SafeArea(
                    top: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 440),
                        child: _BottomBar(
                          tabs: _tabs,
                          index: index,
                          pulse: pending,
                          onSelect: _select,
                          onCapture: _capture,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _BottomBar extends StatelessWidget {
  const _BottomBar({
    required this.tabs,
    required this.index,
    required this.pulse,
    required this.onSelect,
    required this.onCapture,
  });

  final List<_Tab> tabs;
  final int index;
  final bool pulse;
  final ValueChanged<int> onSelect;
  final VoidCallback onCapture;

  @override
  Widget build(BuildContext context) {
    Widget item(int i) => Expanded(
      child: _NavItem(
        tab: tabs[i],
        selected: index == i,
        onTap: () => onSelect(i),
      ),
    );

    return GlassContainer(
      radius: 36,
      blur: 24,
      padding: const EdgeInsets.all(8),
      child: Row(
        children: [
          item(0),
          item(1),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: _CaptureButton(onTap: onCapture, pulse: pulse),
          ),
          item(2),
          item(3),
        ],
      ),
    );
  }
}

class _SideRail extends StatelessWidget {
  const _SideRail({
    required this.tabs,
    required this.index,
    required this.pulse,
    required this.onSelect,
    required this.onCapture,
  });

  final List<_Tab> tabs;
  final int index;
  final bool pulse;
  final ValueChanged<int> onSelect;
  final VoidCallback onCapture;

  @override
  Widget build(BuildContext context) {
    final p = GlassPalette.of(context);

    return GlassContainer(
      width: 92,
      radius: 38,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 18),
      child: Column(
        children: [
          Text(
            'Daymark',
            style: glassFont(
              size: 16,
              weight: FontWeight.w900,
              color: p.textPrimary,
              letterSpacing: -0.4,
            ),
          ),
          const SizedBox(height: 18),
          for (var i = 0; i < tabs.length; i++) ...[
            _NavItem(
              tab: tabs[i],
              selected: index == i,
              onTap: () => onSelect(i),
            ),
            const SizedBox(height: 6),
          ],
          const Spacer(),
          _CaptureButton(onTap: onCapture, pulse: pulse),
        ],
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.tab,
    required this.selected,
    required this.onTap,
  });

  final _Tab tab;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = GlassPalette.of(context);
    final color = selected ? p.textPrimary : p.textSecondary;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        if (!selected) Haptics.tap();
        onTap();
      },
      child: AnimatedContainer(
        duration: Dz.base,
        curve: Dz.curve,
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 2),
        decoration: BoxDecoration(
          color: selected ? p.chipFill : Colors.transparent,
          borderRadius: BorderRadius.circular(22),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedScale(
              scale: selected ? 1.1 : 1,
              duration: Dz.base,
              curve: Dz.spring,
              child: DzIcon(
                tab.icon,
                size: 23,
                color: color,
                stroke: selected ? 2.1 : 1.8,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              tab.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: glassFont(
                size: 10.5,
                weight: selected ? FontWeight.w800 : FontWeight.w600,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The big round camera button. It glows softly while a photo is waiting.
class _CaptureButton extends StatefulWidget {
  const _CaptureButton({required this.onTap, required this.pulse});

  final VoidCallback onTap;
  final bool pulse;

  @override
  State<_CaptureButton> createState() => _CaptureButtonState();
}

class _CaptureButtonState extends State<_CaptureButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
  );

  @override
  void initState() {
    super.initState();
    if (widget.pulse) _controller.repeat(reverse: true);
  }

  @override
  void didUpdateWidget(covariant _CaptureButton oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.pulse && !_controller.isAnimating) {
      _controller.repeat(reverse: true);
    } else if (!widget.pulse && _controller.isAnimating) {
      _controller.stop();
      _controller.value = 0;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = GlassPalette.of(context);

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final g = _controller.value;

        return TapScale(
          onTap: () {
            Haptics.medium();
            widget.onTap();
          },
          hoverScale: 1.06,
          pressScale: 0.9,
          borderRadius: BorderRadius.circular(29),
          child: Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: p.textPrimary,
              boxShadow: [
                BoxShadow(
                  color: p.textPrimary.withValues(alpha: 0.18 + 0.22 * g),
                  blurRadius: 14 + 14 * g,
                  spreadRadius: 1.5 * g,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            alignment: Alignment.center,
            child: DzIcon(DzI.camera, size: 26, color: p.onInk, stroke: 2),
          ),
        );
      },
    );
  }
}

class _PickChallengeSheet extends StatelessWidget {
  const _PickChallengeSheet({required this.options});

  final List<ChallengeStats> options;

  @override
  Widget build(BuildContext context) {
    final p = GlassPalette.of(context);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Which challenge?',
          style: glassFont(
            size: 21,
            weight: FontWeight.w900,
            color: p.textPrimary,
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Pick the one you are photographing.',
          style: glassFont(
            size: 13.5,
            weight: FontWeight.w500,
            color: p.textSecondary,
          ),
        ),
        const SizedBox(height: 16),
        for (final s in options) ...[
          DzCard(
            onTap: () => Navigator.pop(context, s.challenge),
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Text(s.challenge.emoji, style: const TextStyle(fontSize: 26)),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        s.challenge.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: glassFont(
                          size: 15.5,
                          weight: FontWeight.w800,
                          color: p.textPrimary,
                        ),
                      ),
                      Text(
                        'Day ${s.dayNumber} of ${s.total}',
                        style: glassFont(
                          size: 12.5,
                          weight: FontWeight.w600,
                          color: p.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                DzIcon(DzI.chevron, size: 20, color: p.textSecondary),
              ],
            ),
          ),
          const SizedBox(height: 10),
        ],
      ],
    );
  }
}
