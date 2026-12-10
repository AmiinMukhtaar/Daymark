import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'core/theme/theme_controller.dart';
import 'data/database/local_database.dart';
import 'data/repositories/daymark_repository.dart';
import 'data/repositories/daymark_store.dart';
import 'services/app_lock_service.dart';
import 'services/app_preferences.dart';
import 'services/notification_service.dart';
import 'services/photo_storage_service.dart';
import 'services/widget_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

  await appPreferences.init();
  await appLock.init();
  registerNotificationTap();
  await appThemeController.load();
  await PhotoStorageService.instance.init();

  final repository = DaymarkRepository(await LocalDatabase.open());
  final data = await repository.load();

  runApp(
    ProviderScope(
      overrides: [
        repositoryProvider.overrideWithValue(repository),
        initialDataProvider.overrideWithValue(data),
      ],
      child: const DaymarkApp(),
    ),
  );

  // Set up reminders after the first frame so startup stays fast.
  unawaited(_startNotifications(data));
  unawaited(WidgetService.update(data));
}

Future<void> _startNotifications(DaymarkData data) async {
  try {
    await NotificationService.instance.init();
    await NotificationService.instance.syncAll(
      challenges: data.challenges,
      checkIns: data.checkIns,
      enabled: appPreferences.notificationsEnabled,
      nudge: appPreferences.eveningNudge,
    );
  } catch (e) {
    debugPrint('Daymark: notification startup failed: $e');
  }
}
