import 'package:flutter/services.dart';

/// One place for every vibration in the app.
abstract final class Haptics {
  static void tap() => HapticFeedback.selectionClick();

  static void light() => HapticFeedback.lightImpact();

  static void medium() => HapticFeedback.mediumImpact();

  /// A double tap used when a photo is saved or a challenge is finished.
  static Future<void> success() async {
    HapticFeedback.mediumImpact();
    await Future<void>.delayed(const Duration(milliseconds: 110));
    HapticFeedback.lightImpact();
  }
}
