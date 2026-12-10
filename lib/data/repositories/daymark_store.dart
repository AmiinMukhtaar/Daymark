import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/date_utils.dart';
import '../../services/app_preferences.dart';
import '../../services/notification_service.dart';
import '../../services/photo_storage_service.dart';
import '../../services/streak_service.dart';
import '../../services/widget_service.dart';
import '../database/local_database.dart';
import '../models/challenge.dart';
import '../models/check_in.dart';
import 'daymark_repository.dart';

/// Overridden in main() with the data read from disk at startup.
final Provider<DaymarkData> initialDataProvider = Provider<DaymarkData>(
  (ref) => throw UnimplementedError('initialDataProvider must be overridden'),
);

final Provider<DaymarkRepository> repositoryProvider = Provider<DaymarkRepository>(
  (ref) => throw UnimplementedError('repositoryProvider must be overridden'),
);

final NotifierProvider<DaymarkStore, DaymarkData> daymarkStoreProvider =
    NotifierProvider<DaymarkStore, DaymarkData>(DaymarkStore.new);

/// Which tab the main shell shows (0 Today, 1 Challenges, 2 Journey, 3 Settings).
final NotifierProvider<ShellIndexNotifier, int> shellIndexProvider =
    NotifierProvider<ShellIndexNotifier, int>(ShellIndexNotifier.new);

class ShellIndexNotifier extends Notifier<int> {
  @override
  int build() => 0;

  void select(int index) => state = index;
}

final math.Random _random = math.Random();

String _newId() =>
    '${DateTime.now().microsecondsSinceEpoch}${_random.nextInt(9999)}';

/// The single source of truth for challenges and photos. Every change is
/// saved to disk and keeps the daily reminders in step.
class DaymarkStore extends Notifier<DaymarkData> {
  @override
  DaymarkData build() => ref.read(initialDataProvider);

  DaymarkRepository get _repo => ref.read(repositoryProvider);

  Future<void> _commit(DaymarkData next) async {
    state = next;
    await _repo.save(next);
    unawaited(WidgetService.update(next));
  }

  Future<Challenge> createChallenge({
    required String title,
    required String emoji,
    required int totalDays,
    required DateTime startDate,
    required int colorIndex,
    int? reminderMinutes,
    bool allowRest = false,
    String? metricName,
    String? metricUnit,
  }) async {
    final now = DateTime.now();
    final hasMetric = metricName != null && metricName.trim().isNotEmpty;

    final challenge = Challenge(
      id: _newId(),
      title: title.trim(),
      emoji: emoji,
      totalDays: totalDays,
      startDate: dateOnly(startDate),
      colorIndex: colorIndex,
      notifId: (now.millisecondsSinceEpoch ~/ 1000) % 2000000000,
      createdAt: now,
      reminderMinutes: reminderMinutes,
      allowRest: allowRest,
      metricName: hasMetric ? metricName.trim() : null,
      metricUnit: hasMetric ? (metricUnit ?? '').trim() : null,
    );

    await _commit(
      DaymarkData(
        challenges: [...state.challenges, challenge],
        checkIns: state.checkIns,
      ),
    );

    unawaited(_syncReminder(challenge));
    return challenge;
  }

  /// Changes a challenge's name, icon, colour, length, reminder, rest-day
  /// option or tracked number. The start date stays, and the length can't
  /// drop below the last photo.
  Future<void> updateChallenge({
    required String id,
    required String title,
    required String emoji,
    required int totalDays,
    required int colorIndex,
    int? reminderMinutes,
    bool allowRest = false,
    String? metricName,
    String? metricUnit,
  }) async {
    final matches = state.challenges.where((c) => c.id == id);
    if (matches.isEmpty) return;

    var lastPhotoDay = 1;
    for (final c in state.checkIns) {
      if (c.challengeId == id && c.dayNumber > lastPhotoDay) {
        lastPhotoDay = c.dayNumber;
      }
    }

    final hasMetric = metricName != null && metricName.trim().isNotEmpty;
    final length = math.max(totalDays, lastPhotoDay);

    final updated = matches.first.copyWith(
      title: title.trim(),
      emoji: emoji,
      totalDays: length,
      colorIndex: colorIndex,
      reminderMinutes: reminderMinutes,
      clearReminder: reminderMinutes == null,
      allowRest: allowRest,
      restDays: allowRest
          ? matches.first.restDays.where((d) => d <= length).toList()
          : const <int>[],
      metricName: hasMetric ? metricName.trim() : null,
      metricUnit: hasMetric ? (metricUnit ?? '').trim() : null,
      clearMetric: !hasMetric,
    );

    await _commit(
      DaymarkData(
        challenges: [for (final c in state.challenges) c.id == id ? updated : c],
        checkIns: state.checkIns,
      ),
    );

    unawaited(_syncReminder(updated));
  }

  Future<void> deleteChallenge(String id) async {
    final matches = state.challenges.where((c) => c.id == id);
    if (matches.isEmpty) return;
    final challenge = matches.first;

    await PhotoStorageService.instance.deleteChallenge(id);
    unawaited(NotificationService.instance.cancelChallenge(challenge.notifId));

    await _commit(
      DaymarkData(
        challenges: state.challenges.where((c) => c.id != id).toList(),
        checkIns: state.checkIns.where((c) => c.challengeId != id).toList(),
      ),
    );
  }

  Future<CheckIn> addCheckIn({
    required String challengeId,
    required int dayNumber,
    required String photo,
    String note = '',
    int? mood,
    double? metric,
  }) async {
    final challenge = state.challenges.firstWhere((c) => c.id == challengeId);

    final checkIn = CheckIn(
      id: _newId(),
      challengeId: challengeId,
      dayNumber: dayNumber,
      date: addDays(challenge.startDate, dayNumber - 1),
      photo: photo,
      note: note.trim(),
      mood: mood,
      metric: metric,
      createdAt: DateTime.now(),
    );

    // One photo per day: a new one replaces the old one.
    final others = state.checkIns
        .where((c) => !(c.challengeId == challengeId && c.dayNumber == dayNumber))
        .toList();

    // A photo replaces a rest day on the same day.
    final updatedChallenge = challenge.restDays.contains(dayNumber)
        ? challenge.copyWith(
            restDays: challenge.restDays.where((d) => d != dayNumber).toList(),
          )
        : challenge;

    await _commit(
      DaymarkData(
        challenges: [
          for (final c in state.challenges)
            c.id == challengeId ? updatedChallenge : c,
        ],
        checkIns: [...others, checkIn],
      ),
    );

    unawaited(_syncReminder(updatedChallenge));
    return checkIn;
  }

  Future<void> removeCheckIn(String id) async {
    final matches = state.checkIns.where((c) => c.id == id);
    if (matches.isEmpty) return;
    final checkIn = matches.first;

    await PhotoStorageService.instance.delete(checkIn.photo);

    await _commit(
      DaymarkData(
        challenges: state.challenges,
        checkIns: state.checkIns.where((c) => c.id != id).toList(),
      ),
    );

    final owner = state.challenges.where((c) => c.id == checkIn.challengeId);
    if (owner.isNotEmpty) unawaited(_syncReminder(owner.first));
  }

  /// Changes the note, mood and number of one photo.
  Future<void> updateDetails(
    String checkInId, {
    required String note,
    int? mood,
    double? metric,
  }) async {
    await _commit(
      DaymarkData(
        challenges: state.challenges,
        checkIns: [
          for (final c in state.checkIns)
            c.id == checkInId
                ? c.copyWith(
                    note: note.trim(),
                    mood: mood,
                    clearMood: mood == null,
                    metric: metric,
                    clearMetric: metric == null,
                  )
                : c,
        ],
      ),
    );
  }

  /// Marks [day] as a rest day (it keeps the streak alive, no photo needed).
  Future<void> markRestDay(String challengeId, int day) async {
    final matches = state.challenges.where((c) => c.id == challengeId);
    if (matches.isEmpty) return;

    final challenge = matches.first;
    if (challenge.restDays.contains(day)) return;

    final updated = challenge.copyWith(restDays: [...challenge.restDays, day]);

    await _commit(
      DaymarkData(
        challenges: [for (final c in state.challenges) c.id == challengeId ? updated : c],
        checkIns: state.checkIns,
      ),
    );

    unawaited(_syncReminder(updated));
  }

  Future<void> unmarkRestDay(String challengeId, int day) async {
    final matches = state.challenges.where((c) => c.id == challengeId);
    if (matches.isEmpty) return;

    final updated = matches.first.copyWith(
      restDays: matches.first.restDays.where((d) => d != day).toList(),
    );

    await _commit(
      DaymarkData(
        challenges: [for (final c in state.challenges) c.id == challengeId ? updated : c],
        checkIns: state.checkIns,
      ),
    );

    unawaited(_syncReminder(updated));
  }

  /// Replaces everything (used when restoring a backup).
  Future<void> replaceAll(DaymarkData data) async {
    await _commit(data);
    unawaited(resyncAllReminders());
  }

  /// Re-schedules every reminder (after a notification setting changes).
  Future<void> resyncAllReminders() async {
    await NotificationService.instance.syncAll(
      challenges: state.challenges,
      checkIns: state.checkIns,
      enabled: appPreferences.notificationsEnabled,
      nudge: appPreferences.eveningNudge,
    );
  }

  Future<void> _syncReminder(Challenge challenge) async {
    try {
      final stats = StreakService.compute(challenge, state.checkIns);

      await NotificationService.instance.syncChallenge(
        challenge,
        enabled: appPreferences.notificationsEnabled && !stats.finished,
        skipToday: stats.doneToday || stats.restToday,
        nudge: appPreferences.eveningNudge,
      );
    } catch (e) {
      debugPrint('Daymark: could not sync reminder: $e');
    }
  }
}
