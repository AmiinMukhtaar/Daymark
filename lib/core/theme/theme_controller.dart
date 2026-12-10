import 'dart:ui' show Brightness, PlatformDispatcher;

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_theme.dart';

/// Remembers whether the user picked the light or the dark theme.
/// On the very first launch it follows the phone's own setting.
class ThemeController extends ChangeNotifier {
  static const String _key = 'daymark_theme';

  AppThemeVariant _variant = AppThemeVariant.dark;

  AppThemeVariant get variant => _variant;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_key);

    if (saved == AppThemeVariant.light.name) {
      _variant = AppThemeVariant.light;
    } else if (saved == AppThemeVariant.dark.name) {
      _variant = AppThemeVariant.dark;
    } else {
      _variant = PlatformDispatcher.instance.platformBrightness ==
              Brightness.light
          ? AppThemeVariant.light
          : AppThemeVariant.dark;
    }
  }

  Future<void> setVariant(AppThemeVariant variant) async {
    if (variant == _variant) return;

    _variant = variant;
    notifyListeners();

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, variant.name);
  }
}

final ThemeController appThemeController = ThemeController();
