import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../data/models/challenge.dart';
import '../data/models/check_in.dart';
import 'streak_service.dart';

/// Daily reminders, one repeating notification per challenge, plus an
/// optional evening nudge. When today's photo is already taken (or today is
/// a rest day) the first reminder moves to tomorrow so nobody is nagged.
class NotificationService {
  NotificationService._();

  static final NotificationService instance = NotificationService._();

  /// Called when the user taps a reminder (or its "Take photo" button).
  /// The app sets this to open the challenge.
  static void Function(String challengeId)? onOpenChallenge;

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _ready = false;

  /// Reminders run on Android and iOS phones. On Windows, Linux, macOS and
  /// the web the app simply skips them (no errors).
  static bool get isSupported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  /// The evening nudge has its own notification id.
  static int _nudgeId(int notifId) => (notifId + 500000000) % 2000000000;

  Future<void> init() async {
    if (_ready || !isSupported) return;

    try {
      tzdata.initializeTimeZones();
      final info = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(info.identifier));
    } catch (e) {
      debugPrint('Daymark: timezone setup failed: $e');
    }

    try {
      const settings = InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      );

      await _plugin.initialize(
        settings: settings,
        onDidReceiveNotificationResponse: (response) {
          final id = response.payload;
          if (id != null && id.isNotEmpty) onOpenChallenge?.call(id);
        },
      );
      _ready = true;
    } catch (e) {
      debugPrint('Daymark: notifications are not available here: $e');
    }
  }

  /// Asks the system for permission. Returns true when granted.
  Future<bool> requestPermission() async {
    await init();
    if (!_ready) return false;

    try {
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      final ios = _plugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >();

      final androidResult = await android?.requestNotificationsPermission();
      final iosResult = await ios?.requestPermissions(
        alert: true,
        badge: true,
        sound: true,
      );

      return androidResult ?? iosResult ?? false;
    } catch (e) {
      debugPrint('Daymark: permission request failed: $e');
      return false;
    }
  }

  tz.TZDateTime _nextTime(int minutes, {required bool skipToday}) {
    final now = tz.TZDateTime.now(tz.local);

    var when = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      minutes ~/ 60,
      minutes % 60,
    );

    if (skipToday || !when.isAfter(now)) {
      when = tz.TZDateTime(
        tz.local,
        now.year,
        now.month,
        now.day + 1,
        minutes ~/ 60,
        minutes % 60,
      );
    }

    return when;
  }

  Future<void> syncChallenge(
    Challenge challenge, {
    required bool enabled,
    required bool skipToday,
    bool nudge = false,
  }) async {
    await init();
    if (!_ready) return;

    try {
      final minutes = challenge.reminderMinutes;

      if (!enabled || minutes == null) {
        await _plugin.cancel(id: challenge.notifId);
        await _plugin.cancel(id: _nudgeId(challenge.notifId));
        return;
      }

      const actions = <AndroidNotificationAction>[
        AndroidNotificationAction(
          'take_photo',
          'Take photo',
          showsUserInterface: true,
        ),
      ];

      await _plugin.zonedSchedule(
        id: challenge.notifId,
        title: '${challenge.emoji} ${challenge.title}',
        body: "Time for today's photo. Keep the streak going!",
        scheduledDate: _nextTime(minutes, skipToday: skipToday),
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            'daymark_daily',
            'Daily reminders',
            channelDescription: 'A daily nudge to take your photo',
            importance: Importance.high,
            priority: Priority.high,
            actions: actions,
          ),
          iOS: DarwinNotificationDetails(),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.time,
        payload: challenge.id,
      );

      // A second, gentler nudge a few hours later, never after 9:30 PM.
      final nudgeMinutes = math.min(minutes + 180, 21 * 60 + 30);

      if (nudge && nudgeMinutes - minutes >= 45) {
        await _plugin.zonedSchedule(
          id: _nudgeId(challenge.notifId),
          title: '${challenge.emoji} Still time for today',
          body: 'Your photo for "${challenge.title}" is still waiting.',
          scheduledDate: _nextTime(nudgeMinutes, skipToday: skipToday),
          notificationDetails: const NotificationDetails(
            android: AndroidNotificationDetails(
              'daymark_nudge',
              'Evening nudge',
              channelDescription: 'A second reminder if the photo is not taken',
              importance: Importance.defaultImportance,
              priority: Priority.defaultPriority,
              actions: actions,
            ),
            iOS: DarwinNotificationDetails(),
          ),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          matchDateTimeComponents: DateTimeComponents.time,
          payload: challenge.id,
        );
      } else {
        await _plugin.cancel(id: _nudgeId(challenge.notifId));
      }
    } catch (e) {
      debugPrint('Daymark: could not schedule reminder: $e');
    }
  }

  Future<void> syncAll({
    required List<Challenge> challenges,
    required List<CheckIn> checkIns,
    required bool enabled,
    bool nudge = false,
  }) async {
    for (final challenge in challenges) {
      final stats = StreakService.compute(challenge, checkIns);

      await syncChallenge(
        challenge,
        enabled: enabled && !stats.finished,
        skipToday: stats.doneToday || stats.restToday,
        nudge: nudge,
      );
    }
  }

  Future<void> cancelChallenge(int notifId) async {
    await init();
    if (!_ready) return;

    try {
      await _plugin.cancel(id: notifId);
      await _plugin.cancel(id: _nudgeId(notifId));
    } catch (_) {}
  }
}
