import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../domain/notification_planner.dart';

/// Phone notifications. The planner decides what to send; this class only
/// hands that list to the operating system. Every call is wrapped so a
/// missing permission or unsupported platform never breaks the app.
abstract class NotificationService {
  /// True when phone notifications are compiled into this build.
  bool get isAvailable;

  Future<void> init();

  /// Asks the user for permission. Returns true if notifications are allowed.
  Future<bool> requestPermission();

  /// Replaces every scheduled notification with [plan].
  Future<void> sync(List<PlannedNotification> plan);

  Future<void> cancelAll();
  Future<void> showTest();
}

class NoopNotificationService implements NotificationService {
  @override
  bool get isAvailable => false;
  @override
  Future<void> init() async {}
  @override
  Future<bool> requestPermission() async => false;
  @override
  Future<void> sync(List<PlannedNotification> plan) async {}
  @override
  Future<void> cancelAll() async {}
  @override
  Future<void> showTest() async {}
}

class LocalNotificationService implements NotificationService {
  @override
  bool get isAvailable => true;

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;

  static const _channels = <String, List<String>>{
    'quests': ['Quests', 'Daily quest reminders'],
    'emergency': ['Emergency quests', 'Timed surprise quests'],
    'boss': ['Boss raids', 'Weekly boss warnings'],
    'penalty': ['Penalties', 'Penalty quest notices'],
  };

  NotificationDetails _details(String channel) {
    final info = _channels[channel] ?? _channels['quests']!;
    return NotificationDetails(
      android: AndroidNotificationDetails(
        'hunter_$channel',
        info[0],
        channelDescription: info[1],
        importance: channel == 'emergency' ? Importance.max : Importance.high,
        priority: Priority.high,
      ),
      iOS: const DarwinNotificationDetails(),
    );
  }

  @override
  Future<void> init() async {
    if (kIsWeb || _ready) return;
    try {
      tzdata.initializeTimeZones();
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
          iOS: DarwinInitializationSettings(
            requestAlertPermission: false,
            requestBadgePermission: false,
            requestSoundPermission: false,
          ),
        ),
      );
      _ready = true;
    } catch (e) {
      debugPrint('Notifications unavailable: $e');
    }
  }

  @override
  Future<bool> requestPermission() async {
    await init();
    if (!_ready) return false;
    try {
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      if (android != null) return await android.requestNotificationsPermission() ?? false;
      final ios = _plugin.resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin>();
      if (ios != null) {
        return await ios.requestPermissions(alert: true, badge: true, sound: true) ?? false;
      }
    } catch (e) {
      debugPrint('Permission request failed: $e');
    }
    return false;
  }

  @override
  Future<void> sync(List<PlannedNotification> plan) async {
    await init();
    if (!_ready) return;
    try {
      await _plugin.cancelAllPendingNotifications();
      for (final n in plan) {
        await _plugin.zonedSchedule(
          id: n.id,
          title: n.title,
          body: n.body,
          // The instant is what matters, so this is correct in any time zone.
          scheduledDate: tz.TZDateTime.from(n.at, tz.UTC),
          notificationDetails: _details(n.channel),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        );
      }
    } catch (e) {
      debugPrint('Could not schedule notifications: $e');
    }
  }

  @override
  Future<void> cancelAll() async {
    if (!_ready) return;
    try {
      await _plugin.cancelAllPendingNotifications();
    } catch (e) {
      debugPrint('Could not cancel notifications: $e');
    }
  }

  @override
  Future<void> showTest() async {
    await init();
    if (!_ready) return;
    try {
      await _plugin.show(
        id: 999,
        title: '[ System check ]',
        body: 'Notifications are working. The System will reach you here.',
        notificationDetails: _details('quests'),
      );
    } catch (e) {
      debugPrint('Test notification failed: $e');
    }
  }
}

final notificationServiceProvider =
    Provider<NotificationService>((ref) => LocalNotificationService());
