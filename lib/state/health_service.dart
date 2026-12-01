import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:health/health.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/engine.dart';
import '../domain/heart.dart';

/// Whether health data can be used on this phone.
enum HealthStatus {
  /// Not available: web, desktop, or this build has no health plugin.
  unsupported,

  /// Android without the Health Connect app installed.
  needsInstall,

  /// Ready to ask for permission or already allowed.
  ready,
}

/// Apple Health (iOS) and Health Connect (Android), read through the `health`
/// plugin. Every call is wrapped so a missing app, a denied permission or an
/// unsupported platform just returns "nothing" instead of breaking the app.
abstract class HealthService {
  Future<HealthStatus> status();

  /// Asks for permission to read steps and write workouts.
  Future<bool> connect();

  /// Steps since midnight, or null if unavailable.
  Future<int?> todaySteps();

  /// Saves a finished workout. Returns true if the phone accepted it.
  Future<bool> writeWorkout({
    required HealthWorkoutKind kind,
    required DateTime start,
    required DateTime end,
    required String title,
  });

  Future<void> installHealthConnect();

  /// Last night's sleep in minutes, from the watch via the health store.
  Future<int?> sleepMinutesLastNight();

  /// The most recent resting heart rate from the watch.
  Future<int?> restingHeartRate();
}

class NoopHealthService implements HealthService {
  @override
  Future<HealthStatus> status() async => HealthStatus.unsupported;
  @override
  Future<bool> connect() async => false;
  @override
  Future<int?> todaySteps() async => null;
  @override
  Future<bool> writeWorkout({
    required HealthWorkoutKind kind,
    required DateTime start,
    required DateTime end,
    required String title,
  }) async =>
      false;
  @override
  Future<void> installHealthConnect() async {}
  @override
  Future<int?> sleepMinutesLastNight() async => null;
  @override
  Future<int?> restingHeartRate() async => null;
}

class PluginHealthService implements HealthService {
  final Health _health = Health();
  bool _configured = false;

  static const _types = [
    HealthDataType.STEPS,
    HealthDataType.WORKOUT,
    HealthDataType.SLEEP_ASLEEP,
    HealthDataType.RESTING_HEART_RATE,
  ];
  static const _access = [
    HealthDataAccess.READ,
    HealthDataAccess.READ_WRITE,
    HealthDataAccess.READ,
    HealthDataAccess.READ,
  ];

  bool get _supported => !kIsWeb && (Platform.isAndroid || Platform.isIOS);

  Future<void> _configure() async {
    if (_configured) return;
    await _health.configure();
    _configured = true;
  }

  @override
  Future<HealthStatus> status() async {
    if (!_supported) return HealthStatus.unsupported;
    try {
      await _configure();
      if (Platform.isAndroid && !await _health.isHealthConnectAvailable()) {
        return HealthStatus.needsInstall;
      }
      return HealthStatus.ready;
    } catch (e) {
      debugPrint('Health status failed: $e');
      return HealthStatus.unsupported;
    }
  }

  @override
  Future<bool> connect() async {
    if (await status() != HealthStatus.ready) return false;
    try {
      // Step counts also need the Activity Recognition runtime permission.
      if (Platform.isAndroid) await Permission.activityRecognition.request();
      return await _health.requestAuthorization(_types, permissions: _access);
    } catch (e) {
      debugPrint('Health permission failed: $e');
      return false;
    }
  }

  @override
  Future<int?> todaySteps() async {
    if (await status() != HealthStatus.ready) return null;
    try {
      final now = DateTime.now();
      final midnight = DateTime(now.year, now.month, now.day);
      return await _health.getTotalStepsInInterval(midnight, now);
    } catch (e) {
      debugPrint('Reading steps failed: $e');
      return null;
    }
  }

  HealthWorkoutActivityType _type(HealthWorkoutKind kind) {
    switch (kind) {
      case HealthWorkoutKind.strength:
        return HealthWorkoutActivityType.FUNCTIONAL_STRENGTH_TRAINING;
      case HealthWorkoutKind.interval:
        return HealthWorkoutActivityType.HIGH_INTENSITY_INTERVAL_TRAINING;
      case HealthWorkoutKind.mindBody:
        return HealthWorkoutActivityType.OTHER;
    }
  }

  @override
  Future<bool> writeWorkout({
    required HealthWorkoutKind kind,
    required DateTime start,
    required DateTime end,
    required String title,
  }) async {
    if (await status() != HealthStatus.ready) return false;
    try {
      return await _health.writeWorkoutData(
        activityType: _type(kind),
        start: start,
        end: end,
        title: title,
      );
    } catch (e) {
      debugPrint('Saving workout failed: $e');
      return false;
    }
  }

  @override
  Future<void> installHealthConnect() async {
    try {
      await _health.installHealthConnect();
    } catch (e) {
      debugPrint('Install prompt failed: $e');
    }
  }

  @override
  Future<int?> sleepMinutesLastNight() async {
    if (await status() != HealthStatus.ready) return null;
    try {
      final now = DateTime.now();
      // From 6 pm yesterday, which covers a night that started the evening before.
      final start = DateTime(now.year, now.month, now.day).subtract(const Duration(hours: 6));
      final points = await _health.getHealthDataFromTypes(
        types: [HealthDataType.SLEEP_ASLEEP],
        startTime: start,
        endTime: now,
      );
      var total = 0.0;
      for (final p in points) {
        final v = p.value;
        if (v is NumericHealthValue) total += v.numericValue.toDouble();
      }
      return total > 0 ? total.round() : null;
    } catch (e) {
      debugPrint('Reading sleep failed: $e');
      return null;
    }
  }

  @override
  Future<int?> restingHeartRate() async {
    if (await status() != HealthStatus.ready) return null;
    try {
      final now = DateTime.now();
      final points = await _health.getHealthDataFromTypes(
        types: [HealthDataType.RESTING_HEART_RATE],
        startTime: now.subtract(const Duration(days: 3)),
        endTime: now,
      );
      if (points.isEmpty) return null;
      points.sort((a, b) => a.dateTo.compareTo(b.dateTo));
      final v = points.last.value;
      return v is NumericHealthValue ? v.numericValue.round() : null;
    } catch (e) {
      debugPrint('Reading resting heart rate failed: $e');
      return null;
    }
  }
}

final healthServiceProvider = Provider<HealthService>((ref) => PluginHealthService());

/// Steps since midnight, or null when sync is off or unavailable.
final healthStepsProvider = NotifierProvider<HealthSteps, int?>(HealthSteps.new);

class HealthSteps extends Notifier<int?> {
  @override
  int? build() => null;

  void set(int? steps) => state = steps;
}

/// What the watch has reported to the phone's health store, or null.
final watchSnapshotProvider = NotifierProvider<WatchSnapshotNotifier, WatchSnapshot?>(WatchSnapshotNotifier.new);

class WatchSnapshotNotifier extends Notifier<WatchSnapshot?> {
  @override
  WatchSnapshot? build() => null;

  void set(WatchSnapshot? snapshot) => state = snapshot;
}
