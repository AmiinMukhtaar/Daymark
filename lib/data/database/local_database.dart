import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../models/challenge.dart';
import '../models/check_in.dart';

/// Everything Daymark stores: all challenges and all their check-ins.
@immutable
class DaymarkData {
  const DaymarkData({required this.challenges, required this.checkIns});

  final List<Challenge> challenges;
  final List<CheckIn> checkIns;

  static const DaymarkData empty = DaymarkData(challenges: [], checkIns: []);

  Map<String, dynamic> toJson() => {
    'challenges': challenges.map((c) => c.toJson()).toList(),
    'checkIns': checkIns.map((c) => c.toJson()).toList(),
  };

  factory DaymarkData.fromJson(Map<String, dynamic> map) {
    return DaymarkData(
      challenges: (map['challenges'] as List<dynamic>? ?? const [])
          .map((e) => Challenge.fromJson(e as Map<String, dynamic>))
          .toList(),
      checkIns: (map['checkIns'] as List<dynamic>? ?? const [])
          .map((e) => CheckIn.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

/// Stores [DaymarkData] as one JSON file in the app's documents folder.
/// Small, dependable and easy to swap for drift or isar later: only this
/// class knows how the data is saved.
class LocalDatabase {
  LocalDatabase._(this._file);

  final File _file;

  static Future<LocalDatabase> open() async {
    final dir = await getApplicationDocumentsDirectory();
    return LocalDatabase._(File(p.join(dir.path, 'daymark_data.json')));
  }

  Future<DaymarkData> read() async {
    try {
      if (!await _file.exists()) return DaymarkData.empty;

      final raw = await _file.readAsString();
      final map = jsonDecode(raw) as Map<String, dynamic>;

      final challenges = (map['challenges'] as List<dynamic>? ?? const [])
          .map((e) => Challenge.fromJson(e as Map<String, dynamic>))
          .toList();
      final checkIns = (map['checkIns'] as List<dynamic>? ?? const [])
          .map((e) => CheckIn.fromJson(e as Map<String, dynamic>))
          .toList();

      return DaymarkData(challenges: challenges, checkIns: checkIns);
    } catch (e) {
      debugPrint('Daymark: could not read the database: $e');
      return DaymarkData.empty;
    }
  }

  Future<void> write(DaymarkData data) async {
    final json = jsonEncode({
      'challenges': data.challenges.map((c) => c.toJson()).toList(),
      'checkIns': data.checkIns.map((c) => c.toJson()).toList(),
    });

    await _file.writeAsString(json, flush: true);
  }
}
