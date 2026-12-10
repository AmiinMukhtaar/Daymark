import 'dart:math' as math;

import '../core/utils/date_utils.dart';
import '../data/models/challenge.dart';
import '../data/models/check_in.dart';

enum DayStatus { done, rest, missed, today, upcoming }

/// A moment worth celebrating after a photo is saved.
class Milestone {
  const Milestone(this.title, this.message);

  final String title;
  final String message;
}

/// Everything the screens need to know about one challenge, worked out from
/// its check-ins and today's date.
class ChallengeStats {
  const ChallengeStats({
    required this.challenge,
    required this.checkIns,
    required this.doneDays,
    required this.restSet,
    required this.rawDay,
    required this.started,
    required this.finished,
    required this.completed,
    required this.doneToday,
    required this.restToday,
    required this.doneCount,
    required this.missedCount,
    required this.currentStreak,
    required this.bestStreak,
  });

  final Challenge challenge;

  /// This challenge's check-ins, oldest first.
  final List<CheckIn> checkIns;

  /// Days with a photo.
  final Set<int> doneDays;

  /// Days marked as rest days (without a photo).
  final Set<int> restSet;

  /// Day number of today: 0 or less before the start, above totalDays after
  /// the end.
  final int rawDay;

  final bool started;

  /// Over: the last day has passed or the last day's photo is taken.
  final bool finished;

  /// The last day's photo is taken.
  final bool completed;

  final bool doneToday;
  final bool restToday;

  /// Number of photos.
  final int doneCount;
  final int missedCount;
  final int currentStreak;
  final int bestStreak;

  int get total => challenge.totalDays;

  /// Today's day number kept inside 0..total.
  int get dayNumber => math.min(math.max(rawDay, 0), total);

  double get progress => total == 0 ? 0 : doneCount / total;

  bool get canCapture => started && !finished && !doneToday;

  /// A rest day can be taken today.
  bool get canRestToday =>
      started && !finished && !doneToday && !restToday && canRestOn(rawDay);

  /// One rest day per 7-day block, never on a day that has a photo.
  bool canRestOn(int day) {
    if (!challenge.allowRest) return false;
    if (day < 1 || day > total) return false;
    if (doneDays.contains(day)) return false;

    final block = (day - 1) ~/ 7;
    for (final r in challenge.restDays) {
      if (r != day && (r - 1) ~/ 7 == block) return false;
    }
    return true;
  }

  CheckIn? get latestCheckIn => checkIns.isEmpty ? null : checkIns.last;

  String? get latestPhoto => latestCheckIn?.photo;

  CheckIn? checkInFor(int day) {
    for (final c in checkIns) {
      if (c.dayNumber == day) return c;
    }
    return null;
  }

  CheckIn? get todayCheckIn => checkInFor(rawDay);

  /// One flag per day: filled for photo days and rest days.
  List<bool> get doneFlags => List<bool>.generate(
    total,
    (i) => doneDays.contains(i + 1) || restSet.contains(i + 1),
  );

  /// Index (0-based) of today's segment, or null when it should not glow.
  int? get todayIndex => (started && !finished) ? rawDay - 1 : null;

  DayStatus statusOf(int day) {
    if (doneDays.contains(day)) return DayStatus.done;
    if (restSet.contains(day)) return DayStatus.rest;
    if (day == rawDay && !finished) return DayStatus.today;
    if (day < rawDay) return DayStatus.missed;
    return DayStatus.upcoming;
  }
}

abstract final class StreakService {
  static ChallengeStats compute(
    Challenge challenge,
    List<CheckIn> all, {
    DateTime? now,
  }) {
    final today = dateOnly(now ?? DateTime.now());
    final total = challenge.totalDays;

    final mine = all.where((c) => c.challengeId == challenge.id).toList()
      ..sort((a, b) => a.dayNumber.compareTo(b.dayNumber));
    final doneDays = mine.map((c) => c.dayNumber).toSet();
    final restSet = challenge.restDays
        .where((d) => !doneDays.contains(d) && d >= 1 && d <= total)
        .toSet();

    bool covered(int d) => doneDays.contains(d) || restSet.contains(d);

    final rawDay = daysBetween(challenge.startDate, today) + 1;
    final started = rawDay >= 1;
    final completed = doneDays.contains(total);
    final finished = rawDay > total || completed;
    final doneToday = doneDays.contains(rawDay);
    final restToday = restSet.contains(rawDay);

    // Days that passed without a photo or a rest day.
    var missed = 0;
    final lastPast = math.min(rawDay - 1, total);
    for (var d = 1; d <= lastPast; d++) {
      if (!covered(d)) missed++;
    }

    // Current streak: count back from today (or yesterday while today is
    // still open). Rest days keep it alive but do not add to it.
    var anchor = rawDay > total ? total : rawDay;
    if (rawDay <= total && !covered(anchor)) anchor -= 1;

    var current = 0;
    for (var d = anchor; d >= 1 && covered(d); d--) {
      if (doneDays.contains(d)) current++;
    }

    // Best streak anywhere in the challenge.
    var best = 0;
    var run = 0;
    for (var d = 1; d <= total; d++) {
      if (doneDays.contains(d)) {
        run++;
        best = math.max(best, run);
      } else if (!restSet.contains(d)) {
        run = 0;
      }
    }

    return ChallengeStats(
      challenge: challenge,
      checkIns: mine,
      doneDays: doneDays,
      restSet: restSet,
      rawDay: rawDay,
      started: started,
      finished: finished,
      completed: completed,
      doneToday: doneToday,
      restToday: restToday,
      doneCount: doneDays.length,
      missedCount: missed,
      currentStreak: current,
      bestStreak: best,
    );
  }

  /// A milestone to celebrate right after today's photo is saved, if any.
  /// Finishing the whole challenge has its own, bigger celebration.
  static Milestone? milestoneAfterPhoto(ChallengeStats s) {
    if (s.completed || !s.doneToday) return null;

    if (const [7, 14, 21, 30, 50, 100].contains(s.currentStreak)) {
      return Milestone(
        '${s.currentStreak} day streak!',
        'You showed up ${s.currentStreak} days in a row. Keep it going.',
      );
    }

    if (s.total >= 10 && s.doneCount == (s.total / 2).ceil()) {
      return Milestone(
        'Halfway there!',
        'You are halfway through "${s.challenge.title}".',
      );
    }

    return null;
  }
}
