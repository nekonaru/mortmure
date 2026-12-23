// OS reminder notifications via flutter_local_notifications.
// Every platform call is guarded: a missing plugin or a denied permission
// must never stop the game from starting.
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import 'profile.dart';
import 'reminders.dart';

class NotificationService {
  NotificationService._();
  static final NotificationService i = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  /// Route from the last tapped notification ('daily', 'wheel' or 'open').
  /// Consumed by the app once it can navigate.
  String? pendingRoute;

  /// Called after [pendingRoute] is set, so the app can act immediately
  /// when it is already running.
  void Function(String route)? onRoute;

  void _handlePayload(String? payload) {
    if (payload == null) return;
    pendingRoute = reminderRouteForPayload(payload);
    onRoute?.call(pendingRoute!);
  }

  Future<void> init() async {
    if (_initialized) return;
    try {
      // Only tz.UTC is used (see rescheduleForProfile), and UTC is built in,
      // so the whole time zone database is not loaded at startup.
      const settings = InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
        macOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      );
      await _plugin.initialize(
        settings: settings,
        onDidReceiveNotificationResponse: (response) => _handlePayload(response.payload),
      );
      // Cold start from a tapped notification: remember where to go.
      final launch = await _plugin.getNotificationAppLaunchDetails();
      if (launch?.didNotificationLaunchApp ?? false) {
        _handlePayload(launch!.notificationResponse?.payload);
      }
      _initialized = true;
    } catch (_) {
      // Headless tests and unsupported platforms land here. Scheduling
      // checks _initialized and simply does nothing.
    }
  }

  /// Asks the OS for notification permission. Returns true when granted
  /// (or when the platform needs no prompt).
  Future<bool> requestPermission() async {
    try {
      await init();
      if (!_initialized) return false;
      bool? granted;
      if (defaultTargetPlatform == TargetPlatform.android) {
        granted = await _plugin
            .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
            ?.requestNotificationsPermission();
      } else if (defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.macOS) {
        final ios = _plugin.resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>();
        granted = await ios?.requestPermissions(alert: true, badge: true, sound: true);
        if (granted == null) {
          final mac = _plugin.resolvePlatformSpecificImplementation<MacOSFlutterLocalNotificationsPlugin>();
          granted = await mac?.requestPermissions(alert: true, badge: true, sound: true);
        }
      }
      return granted ?? true;
    } catch (_) {
      return false;
    }
  }

  /// Cancels everything pending and schedules [planReminders] for [p].
  /// Scheduling is inexact on Android so no exact-alarm permission is needed.
  Future<void> rescheduleForProfile(Profile p) async {
    try {
      await init();
      if (!_initialized) return;
      await _plugin.cancelAllPendingNotifications();
      if (!p.reminders) return;
      final now = DateTime.now();
      final plans = planReminders(
        enabled: p.reminders,
        dailyAvailable: p.dailyAvailable,
        wheelFreeAtMs: p.wheelFreeAt,
        lastSeenMs: p.lastSeen,
        now: now,
        level: p.level,
      );
      const details = NotificationDetails(
        android: AndroidNotificationDetails(
          'reminders',
          'Reminders',
          channelDescription: 'Daily reward, wheel and comeback reminders.',
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
        ),
        iOS: DarwinNotificationDetails(),
        macOS: DarwinNotificationDetails(),
      );
      for (final plan in plans) {
        // TZDateTime.from preserves the instant, so UTC storage fires
        // at the correct local wall-clock time on the device.
        await _plugin.zonedSchedule(
          id: plan.id,
          title: plan.title,
          body: plan.body,
          scheduledDate: tz.TZDateTime.from(plan.when, tz.UTC),
          notificationDetails: details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          payload: plan.payload,
        );
      }
    } catch (_) {
      // Reminders are best effort. The game itself never depends on them.
    }
  }

  Future<void> cancelAll() async {
    try {
      if (!_initialized) await init();
      if (!_initialized) return;
      await _plugin.cancelAllPendingNotifications();
    } catch (_) {}
  }
}
