import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// One prayer entry the scheduler needs: its Arabic name and its local time.
typedef PrayerSlot = ({String name, DateTime time});

/// Schedules a local notification at each prayer time.
///
/// Everything here is best effort: a device that refuses notifications or exact
/// alarms, an unavailable plugin or a timezone lookup that fails must never
/// break the prayer screen, so every call swallows its own errors and falls back
/// to a less precise schedule instead of failing.
class AdhanScheduler {
  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();

  bool _ready = false;

  bool get isSupported => true;

  static const _channelId = 'adhan_v1';
  static const _channelName = 'تنبيه الأذان';
  static const _channelDescription = 'إشعار عند دخول وقت الصلاة';

  /// Alarm-stream audio attributes, so the adhan is audible on a phone that is
  /// on silent or vibrate, the way a clock alarm behaves.
  static const _details = NotificationDetails(
    android: AndroidNotificationDetails(
      _channelId,
      _channelName,
      channelDescription: _channelDescription,
      importance: Importance.max,
      priority: Priority.high,
      playSound: true,
      enableVibration: true,
      audioAttributesUsage: AudioAttributesUsage.alarm,
      category: AndroidNotificationCategory.alarm,
    ),
    iOS: DarwinNotificationDetails(presentSound: true, interruptionLevel: InterruptionLevel.timeSensitive),
  );

  Future<bool> _ensureReady() async {
    if (_ready) return true;
    try {
      tzdata.initializeTimeZones();
      tz.setLocalLocation(tz.getLocation(_locationForOffset(DateTime.now().timeZoneOffset)));
      const settings = InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      );
      await _plugin.initialize(settings);
      _ready = true;
      return true;
    } catch (error) {
      debugPrint('adhan: init failed: $error');
      return false;
    }
  }

  /// Picks a timezone database location that currently matches the device
  /// offset, so scheduled wall-clock times line up with the device clock.
  String _locationForOffset(Duration offset) {
    final millis = offset.inMilliseconds;
    for (final entry in tz.timeZoneDatabase.locations.entries) {
      if (entry.value.currentTimeZone.offset == millis) return entry.key;
    }
    return 'UTC';
  }

  AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();

  /// Asks for the notification permission where the platform needs one.
  Future<bool> ensurePermission() async {
    if (!await _ensureReady()) return false;
    try {
      final android = _android;
      if (android != null) {
        return await android.requestNotificationsPermission() ?? true;
      }
      final ios = _plugin.resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin>();
      if (ios != null) {
        return await ios.requestPermissions(alert: true, sound: true) ?? true;
      }
      return true;
    } catch (error) {
      debugPrint('adhan: permission failed: $error');
      return false;
    }
  }

  /// Asks for the exact-alarm permission on Android 12+, where scheduling a
  /// precise alarm needs the user to allow it.
  Future<bool> ensureExactAlarms() async {
    if (!await _ensureReady()) return false;
    final android = _android;
    if (android == null) return true;
    try {
      final canSchedule = await android.canScheduleExactNotifications() ?? false;
      if (canSchedule) return true;
      return await android.requestExactAlarmsPermission() ?? false;
    } catch (error) {
      debugPrint('adhan: exact alarm permission failed: $error');
      return false;
    }
  }

  /// Replaces any previously scheduled adhan with [prayers].
  Future<void> schedule({
    required List<PrayerSlot> prayers,
    required String city,
    bool askForExact = true,
  }) async {
    if (!await _ensureReady()) return;
    // At app start we never open the system settings page; we only use exact
    // alarms if they are already allowed.
    final exact = askForExact
        ? await ensureExactAlarms()
        : (await _android?.canScheduleExactNotifications() ?? true);
    try {
      await _plugin.cancelAll();
      final now = DateTime.now();
      var id = 100;
      for (final slot in prayers) {
        if (!slot.time.isAfter(now)) continue;
        await _plugin.zonedSchedule(
          id++,
          'حان وقت ${slot.name}',
          city,
          tz.TZDateTime.from(slot.time, tz.local),
          _details,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
          androidScheduleMode: exact
              ? AndroidScheduleMode.exactAllowWhileIdle
              : AndroidScheduleMode.inexactAllowWhileIdle,
        );
      }
    } catch (error) {
      debugPrint('adhan: schedule failed: $error');
    }
  }

  /// Fires one notification immediately, so the user can hear the adhan setup
  /// without waiting for a prayer time.
  Future<void> showTest() async {
    if (!await _ensureReady()) return;
    try {
      await _plugin.show(
        1,
        'تنبيه الأذان يعمل',
        'ستصلك رسالة مثل هذه عند دخول وقت كل صلاة',
        _details,
      );
    } catch (error) {
      debugPrint('adhan: test notification failed: $error');
    }
  }

  Future<void> cancel() async {
    if (!await _ensureReady()) return;
    try {
      await _plugin.cancelAll();
    } catch (error) {
      debugPrint('adhan: cancel failed: $error');
    }
  }
}

AdhanScheduler createAdhanScheduler() => AdhanScheduler();
