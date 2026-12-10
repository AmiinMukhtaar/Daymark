import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// App-wide settings: onboarding, reminders and the default reminder time.
class AppPreferences extends ChangeNotifier {
  late SharedPreferences _prefs;

  bool _onboardingDone = false;
  bool _notificationsEnabled = true;
  bool _eveningNudge = true;
  int _defaultReminderMinutes = 20 * 60;

  bool get onboardingDone => _onboardingDone;
  bool get notificationsEnabled => _notificationsEnabled;

  /// A second, gentler reminder in the evening when the photo is not taken.
  bool get eveningNudge => _eveningNudge;

  /// Minutes since midnight. New challenges start with this reminder time.
  int get defaultReminderMinutes => _defaultReminderMinutes;

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();

    _onboardingDone = _prefs.getBool('onboarding_done') ?? false;
    _notificationsEnabled = _prefs.getBool('notifications_enabled') ?? true;
    _eveningNudge = _prefs.getBool('evening_nudge') ?? true;
    _defaultReminderMinutes = _prefs.getInt('default_reminder') ?? 20 * 60;
  }

  Future<void> setOnboardingDone(bool value) async {
    _onboardingDone = value;
    notifyListeners();
    await _prefs.setBool('onboarding_done', value);
  }

  Future<void> setNotificationsEnabled(bool value) async {
    _notificationsEnabled = value;
    notifyListeners();
    await _prefs.setBool('notifications_enabled', value);
  }

  Future<void> setEveningNudge(bool value) async {
    _eveningNudge = value;
    notifyListeners();
    await _prefs.setBool('evening_nudge', value);
  }

  Future<void> setDefaultReminderMinutes(int minutes) async {
    _defaultReminderMinutes = minutes;
    notifyListeners();
    await _prefs.setInt('default_reminder', minutes);
  }
}

final AppPreferences appPreferences = AppPreferences();
