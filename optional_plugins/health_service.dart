import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:health/health.dart';

import '../domain/engine.dart';

/// Whether health data can be used on this phone.
enum HealthStatus {
  /// Web, desktop, or a phone where the health store cannot be reached.
  unsupported,

  /// Android without the Health Connect app installed.
  needsInstall,

  /// Ready to ask for permission or already allowed.
  ready,
}

/// Apple Health (iOS) and Health Connect (Android). Every call is wrapped so
/// a missing app, a denied permission or an unsupported platform just returns
/// "nothing" instead of breaking the app.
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
}

class PluginHealthService implements HealthService {
  final Health _health = Health();
  bool _configured = false;

  static const _types = [HealthDataType.STEPS, HealthDataType.WORKOUT];
  static const _access = [HealthDataAccess.READ, HealthDataAccess.READ_WRITE];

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
}

final healthServiceProvider = Provider<HealthService>((ref) => PluginHealthService());

/// Steps since midnight, or null when sync is off or unavailable.
final healthStepsProvider = NotifierProvider<HealthSteps, int?>(HealthSteps.new);

class HealthSteps extends Notifier<int?> {
  @override
  int? build() => null;

  void set(int? steps) => state = steps;
}
