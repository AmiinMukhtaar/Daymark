import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/elements/design_kit.dart';
import '../../core/elements/glass_kit.dart';
import '../../core/elements/icons.dart';
import '../../services/app_preferences.dart';
import '../../services/notification_service.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key, required this.onDone});

  final VoidCallback onDone;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _Page {
  const _Page(this.icon, this.title, this.body, this.color);

  final DzI icon;
  final String title;
  final String body;
  final ChallengeColors color;
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  static const List<_Page> _pages = [
    _Page(
      DzI.flame,
      'Show up every day',
      'Pick a routine for 7, 30 or any number of days. Daymark keeps count so you do not have to.',
      ChallengeColors(Color(0xFFFF7A5C), Color(0xFFE8433C)),
    ),
    _Page(
      DzI.camera,
      'One photo. One day.',
      'Take a quick photo each day and get a gentle reminder at the time you choose.',
      ChallengeColors(Color(0xFF6CB6EE), Color(0xFF3D8FE0)),
    ),
    _Page(
      DzI.photo,
      'Watch yourself change',
      'Finish the challenge to see a time-lapse and a before and after of your whole journey.',
      ChallengeColors(Color(0xFFA56BE4), Color(0xFF8048C9)),
    ),
  ];

  final PageController _controller = PageController();
  int _page = 0;
  bool _finishing = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _next() async {
    if (_page < _pages.length - 1) {
      await _controller.nextPage(duration: Dz.slow, curve: Dz.curve);
      return;
    }

    if (_finishing) return;
    setState(() => _finishing = true);

    if (appPreferences.notificationsEnabled &&
        NotificationService.isSupported) {
      final granted = await NotificationService.instance.requestPermission();
      if (!granted) await appPreferences.setNotificationsEnabled(false);
    }

    widget.onDone();
  }

  @override
  Widget build(BuildContext context) {
    final p = GlassPalette.of(context);
    final last = _page == _pages.length - 1;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: GlassBackground(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 12, 16, 0),
                    child: Row(
                      children: [
                        Text(
                          'Daymark',
                          style: glassFont(
                            size: 22,
                            weight: FontWeight.w900,
                            color: p.textPrimary,
                            letterSpacing: -0.6,
                          ),
                        ),
                        const Spacer(),
                        AnimatedOpacity(
                          duration: Dz.base,
                          opacity: last ? 0 : 1,
                          child: DzButton(
                            label: 'Skip',
                            kind: DzButtonKind.ghost,
                            expand: false,
                            height: 40,
                            onTap: last
                                ? null
                                : () => _controller.animateToPage(
                                    _pages.length - 1,
                                    duration: Dz.slow,
                                    curve: Dz.curve,
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: PageView.builder(
                      controller: _controller,
                      itemCount: _pages.length,
                      onPageChanged: (i) => setState(() => _page = i),
                      itemBuilder: (context, i) => _PageView(page: _pages[i]),
                    ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (var i = 0; i < _pages.length; i++)
                        AnimatedContainer(
                          duration: Dz.base,
                          curve: Dz.curve,
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          width: i == _page ? 26 : 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: i == _page
                                ? p.textPrimary
                                : p.textSecondary.withValues(alpha: 0.35),
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
                    child: DzButton(
                      label: last ? 'Get started' : 'Continue',
                      icon: last ? DzI.check : null,
                      loading: _finishing,
                      onTap: _next,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PageView extends StatefulWidget {
  const _PageView({required this.page});

  final _Page page;

  @override
  State<_PageView> createState() => _PageViewState();
}

class _PageViewState extends State<_PageView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _float = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 4),
  )..repeat();

  @override
  void dispose() {
    _float.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = GlassPalette.of(context);
    final page = widget.page;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 28),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(
            height: 260,
            child: AnimatedBuilder(
              animation: _float,
              builder: (context, _) {
                final t = _float.value * 2 * math.pi;

                return Stack(
                  alignment: Alignment.center,
                  children: [
                    Container(
                      width: 230,
                      height: 230,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            page.color.start.withValues(alpha: 0.35),
                            page.color.start.withValues(alpha: 0),
                          ],
                        ),
                      ),
                    ),
                    Transform.translate(
                      offset: Offset(0, 8 * math.sin(t)),
                      child: Container(
                        width: 150,
                        height: 150,
                        decoration: BoxDecoration(
                          gradient: page.color.linear,
                          borderRadius: BorderRadius.circular(46),
                          boxShadow: [
                            BoxShadow(
                              color: page.color.end.withValues(alpha: 0.4),
                              blurRadius: 30,
                              offset: const Offset(0, 16),
                            ),
                          ],
                        ),
                        alignment: Alignment.center,
                        child: DzIcon(
                          page.icon,
                          size: 70,
                          color: Colors.white,
                          stroke: 1.6,
                          fill: true,
                        ),
                      ),
                    ),
                    Positioned(
                      right: 34,
                      top: 24 + 6 * math.sin(t + 1),
                      child: DzIcon(
                        DzI.sparkle,
                        size: 22,
                        color: p.textPrimary.withValues(alpha: 0.55),
                      ),
                    ),
                    Positioned(
                      left: 30,
                      bottom: 40 + 6 * math.sin(t + 2),
                      child: DzIcon(
                        DzI.sparkle,
                        size: 16,
                        color: p.textPrimary.withValues(alpha: 0.4),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
          const SizedBox(height: 24),
          Text(
            page.title,
            textAlign: TextAlign.center,
            style: glassFont(
              size: 30,
              weight: FontWeight.w900,
              color: p.textPrimary,
              letterSpacing: -1,
              height: 1.1,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            page.body,
            textAlign: TextAlign.center,
            style: glassFont(
              size: 15,
              weight: FontWeight.w500,
              color: p.textSecondary,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}
