import 'package:flutter/foundation.dart';
import 'package:home_widget/home_widget.dart';

import '../data/database/local_database.dart';
import 'streak_service.dart';

/// Keeps the Android home screen widget in step with the app: today's
/// challenge, the day count, the streak and whether the photo is done.
abstract final class WidgetService {
  static bool get supported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static Future<void> update(DaymarkData data) async {
    if (!supported) return;

    try {
      final active = [
        for (final c in data.challenges) StreakService.compute(c, data.checkIns),
      ].where((s) => !s.finished).toList()
        ..sort((a, b) {
          final pa = a.canCapture ? 0 : 1;
          final pb = b.canCapture ? 0 : 1;
          return pa != pb ? pa - pb : a.challenge.createdAt.compareTo(b.challenge.createdAt);
        });

      String title = 'Daymark';
      String subtitle = 'No active challenge';
      String status = 'Tap to start one';
      String streak = '';

      if (active.isNotEmpty) {
        final s = active.first;
        title = '${s.challenge.emoji} ${s.challenge.title}';
        subtitle = s.started
            ? 'Day ${s.dayNumber} of ${s.total}'
            : 'Starting soon';
        status = s.doneToday
            ? 'Done for today'
            : (s.restToday ? 'Rest day' : (s.started ? 'Photo waiting' : 'Not started'));
        streak = s.currentStreak > 0 ? '${s.currentStreak} day streak' : '';
      }

      await HomeWidget.saveWidgetData<String>('daymark_title', title);
      await HomeWidget.saveWidgetData<String>('daymark_subtitle', subtitle);
      await HomeWidget.saveWidgetData<String>('daymark_status', status);
      await HomeWidget.saveWidgetData<String>('daymark_streak', streak);
      await HomeWidget.updateWidget(androidName: 'DaymarkWidgetProvider');
    } catch (e) {
      debugPrint('Daymark: could not update the widget: $e');
    }
  }
}
