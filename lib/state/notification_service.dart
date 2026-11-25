import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/notification_planner.dart';

/// Phone notifications.
///
/// This default build has no native notification plugin, so it runs on any
/// Flutter install with no Android or iOS setup. Quests, penalties, emergency
/// quests and the boss still reach the player through the in-app inbox and
/// banners. To add real phone notifications run:
///
///     dart run tool/enable_native_features.dart
///
/// which swaps in `optional_plugins/notification_service.dart`.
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

final notificationServiceProvider =
    Provider<NotificationService>((ref) => NoopNotificationService());
