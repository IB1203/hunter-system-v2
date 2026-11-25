import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/engine.dart';

/// Whether health data can be used on this phone.
enum HealthStatus {
  /// Not available: web, desktop, or this build has no health plugin.
  unsupported,

  /// Android without the Health Connect app installed.
  needsInstall,

  /// Ready to ask for permission or already allowed.
  ready,
}

/// Apple Health (iOS) and Health Connect (Android).
///
/// This default build has no native health plugin, so it runs on any Flutter
/// install with no Android or iOS setup. To add health sync run:
///
///     dart run tool/enable_native_features.dart
///
/// which swaps in `optional_plugins/health_service.dart`.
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

final healthServiceProvider = Provider<HealthService>((ref) => NoopHealthService());

/// Steps since midnight, or null when sync is off or unavailable.
final healthStepsProvider = NotifierProvider<HealthSteps, int?>(HealthSteps.new);

class HealthSteps extends Notifier<int?> {
  @override
  int? build() => null;

  void set(int? steps) => state = steps;
}
