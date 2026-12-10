import '../../core/utils/date_utils.dart';

/// A routine the user wants to keep for [totalDays] days, one photo a day.
class Challenge {
  const Challenge({
    required this.id,
    required this.title,
    required this.emoji,
    required this.totalDays,
    required this.startDate,
    required this.colorIndex,
    required this.notifId,
    required this.createdAt,
    this.reminderMinutes,
    this.allowRest = false,
    this.restDays = const [],
    this.metricName,
    this.metricUnit,
  });

  final String id;
  final String title;
  final String emoji;
  final int totalDays;

  /// First day of the challenge (date only, local time).
  final DateTime startDate;

  /// Index into [ChallengeColors.all].
  final int colorIndex;

  /// Stable id of this challenge's daily reminder notification.
  final int notifId;

  final DateTime createdAt;

  /// Reminder time as minutes since midnight, or null for no reminder.
  final int? reminderMinutes;

  /// One rest day per week keeps the streak alive.
  final bool allowRest;

  /// Day numbers marked as rest days.
  final List<int> restDays;

  /// Optional number to write down with each photo (for example "Weight").
  final String? metricName;
  final String? metricUnit;

  bool get hasMetric => metricName != null && metricName!.trim().isNotEmpty;

  DateTime get endDate => addDays(startDate, totalDays - 1);

  Challenge copyWith({
    String? title,
    String? emoji,
    int? totalDays,
    int? colorIndex,
    int? reminderMinutes,
    bool clearReminder = false,
    bool? allowRest,
    List<int>? restDays,
    String? metricName,
    String? metricUnit,
    bool clearMetric = false,
  }) {
    return Challenge(
      id: id,
      title: title ?? this.title,
      emoji: emoji ?? this.emoji,
      totalDays: totalDays ?? this.totalDays,
      startDate: startDate,
      colorIndex: colorIndex ?? this.colorIndex,
      notifId: notifId,
      createdAt: createdAt,
      reminderMinutes: clearReminder
          ? null
          : (reminderMinutes ?? this.reminderMinutes),
      allowRest: allowRest ?? this.allowRest,
      restDays: restDays ?? this.restDays,
      metricName: clearMetric ? null : (metricName ?? this.metricName),
      metricUnit: clearMetric ? null : (metricUnit ?? this.metricUnit),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'emoji': emoji,
    'totalDays': totalDays,
    'startDate': startDate.toIso8601String(),
    'colorIndex': colorIndex,
    'notifId': notifId,
    'createdAt': createdAt.toIso8601String(),
    'reminderMinutes': reminderMinutes,
    'allowRest': allowRest,
    'restDays': restDays,
    'metricName': metricName,
    'metricUnit': metricUnit,
  };

  factory Challenge.fromJson(Map<String, dynamic> json) {
    return Challenge(
      id: json['id'] as String,
      title: json['title'] as String,
      emoji: (json['emoji'] as String?) ?? '✨',
      totalDays: json['totalDays'] as int,
      startDate: dateOnly(DateTime.parse(json['startDate'] as String)),
      colorIndex: (json['colorIndex'] as int?) ?? 0,
      notifId: json['notifId'] as int,
      createdAt: DateTime.parse(json['createdAt'] as String),
      reminderMinutes: json['reminderMinutes'] as int?,
      allowRest: (json['allowRest'] as bool?) ?? false,
      restDays: ((json['restDays'] as List<dynamic>?) ?? const [])
          .map((e) => e as int)
          .toList(),
      metricName: json['metricName'] as String?,
      metricUnit: json['metricUnit'] as String?,
    );
  }
}
