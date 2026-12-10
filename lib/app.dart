import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'core/elements/design_kit.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_controller.dart';
import 'features/challenges/challenge_detail_screen.dart';
import 'features/onboarding/onboarding_screen.dart';
import 'features/security/app_lock_gate.dart';
import 'features/shell/main_shell.dart';
import 'services/app_preferences.dart';
import 'services/notification_service.dart';

/// Lets a tapped reminder open a screen from outside the widget tree.
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

/// Tapping a reminder (or its "Take photo" button) opens that challenge.
void registerNotificationTap() {
  NotificationService.onOpenChallenge = (id) {
    navigatorKey.currentState?.push(
      dzRoute(ChallengeDetailScreen(challengeId: id)),
    );
  };
}

class DaymarkApp extends StatelessWidget {
  const DaymarkApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appThemeController,
      builder: (context, _) {
        final variant = appThemeController.variant;
        final isDark = variant == AppThemeVariant.dark;

        return MaterialApp(
          title: 'Daymark',
          navigatorKey: navigatorKey,
          debugShowCheckedModeBanner: false,
          theme: AppTheme.themeFor(variant),
          themeAnimationDuration: const Duration(milliseconds: 380),
          builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
            value: SystemUiOverlayStyle(
              statusBarColor: Colors.transparent,
              statusBarIconBrightness: isDark
                  ? Brightness.light
                  : Brightness.dark,
              statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
              systemNavigationBarColor: Colors.transparent,
              systemNavigationBarIconBrightness: isDark
                  ? Brightness.light
                  : Brightness.dark,
            ),
            child: AppLockGate(child: child ?? const SizedBox.shrink()),
          ),
          home: const _Root(),
        );
      },
    );
  }
}

/// Shows onboarding on the first launch, then the main app.
class _Root extends StatelessWidget {
  const _Root();

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appPreferences,
      builder: (context, _) => AnimatedSwitcher(
        duration: const Duration(milliseconds: 600),
        switchInCurve: Curves.easeOutCubic,
        child: appPreferences.onboardingDone
            ? const MainShell(key: ValueKey('shell'))
            : OnboardingScreen(
                key: const ValueKey('onboarding'),
                onDone: () => appPreferences.setOnboardingDone(true),
              ),
      ),
    );
  }
}
