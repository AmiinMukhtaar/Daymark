import '../../core/utils/date_utils.dart';

/// The photo (and optional note, mood and number) for one day of a challenge.
class CheckIn {
  const CheckIn({
    required this.id,
    required this.challengeId,
    required this.dayNumber,
    required this.date,
    required this.photo,
    required this.createdAt,
    this.note = '',
    this.mood,
    this.metric,
  });

  final String id;
  final String challengeId;

  /// 1-based day of the challenge.
  final int dayNumber;

  /// The calendar day this photo belongs to (date only).
  final DateTime date;

  /// Photo path relative to the photo folder (see PhotoStorageService).
  final String photo;

  final DateTime createdAt;
  final String note;

  /// How the day felt, 1 (rough) to 5 (great), or null.
  final int? mood;

  /// The number tracked with this photo (for example weight), or null.
  final double? metric;

  CheckIn copyWith({
    String? note,
    int? mood,
    double? metric,
    bool clearMood = false,
    bool clearMetric = false,
  }) {
    return CheckIn(
      id: id,
      challengeId: challengeId,
      dayNumber: dayNumber,
      date: date,
      photo: photo,
      createdAt: createdAt,
      note: note ?? this.note,
      mood: clearMood ? null : (mood ?? this.mood),
      metric: clearMetric ? null : (metric ?? this.metric),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'challengeId': challengeId,
    'dayNumber': dayNumber,
    'date': date.toIso8601String(),
    'photo': photo,
    'createdAt': createdAt.toIso8601String(),
    'note': note,
    'mood': mood,
    'metric': metric,
  };

  factory CheckIn.fromJson(Map<String, dynamic> json) {
    return CheckIn(
      id: json['id'] as String,
      challengeId: json['challengeId'] as String,
      dayNumber: json['dayNumber'] as int,
      date: dateOnly(DateTime.parse(json['date'] as String)),
      photo: json['photo'] as String,
      createdAt: DateTime.parse(json['createdAt'] as String),
      note: (json['note'] as String?) ?? '',
      mood: json['mood'] as int?,
      metric: (json['metric'] as num?)?.toDouble(),
    );
  }
}
