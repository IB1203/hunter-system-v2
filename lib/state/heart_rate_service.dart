import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_controller.dart';

/// A Bluetooth heart-rate sensor found nearby.
class HeartDevice {
  const HeartDevice({required this.id, required this.name, required this.rssi});

  final String id;
  final String name;
  final int rssi;
}

/// Live heart rate over Bluetooth Low Energy, using the open "Heart Rate"
/// profile that chest straps, arm bands and many watches support.
///
/// This default build has no Bluetooth plugin, so it runs on any Flutter
/// install with no Android or iOS setup. To turn it on run
///
///     dart run tool/enable_native_features.dart
///
/// which swaps in `optional_plugins/heart_rate_service.dart`.
abstract class HeartRateService {
  /// True when Bluetooth support is compiled into this build.
  bool get isAvailable;

  /// Asks for the Bluetooth (and, on older Android, location) permissions.
  Future<bool> requestPermissions();

  /// Nearby sensors that advertise heart rate. Cancel the subscription to stop.
  Stream<HeartDevice> scan();

  /// Beats per minute from a sensor. Cancel the subscription to disconnect.
  Stream<int> connect(String deviceId);
}

class NoopHeartRateService implements HeartRateService {
  @override
  bool get isAvailable => false;
  @override
  Future<bool> requestPermissions() async => false;
  @override
  Stream<HeartDevice> scan() => const Stream.empty();
  @override
  Stream<int> connect(String deviceId) => const Stream.empty();
}

final heartRateServiceProvider = Provider<HeartRateService>((ref) => NoopHeartRateService());

enum HeartLink { off, connecting, live }

class LiveHeartState {
  const LiveHeartState({this.link = HeartLink.off, this.bpm, this.name = '', this.error});

  final HeartLink link;
  final int? bpm;
  final String name;
  final String? error;

  LiveHeartState copyWith({HeartLink? link, int? bpm, bool clearBpm = false, String? name, String? error, bool clearError = false}) =>
      LiveHeartState(
        link: link ?? this.link,
        bpm: clearBpm ? null : (bpm ?? this.bpm),
        name: name ?? this.name,
        error: clearError ? null : (error ?? this.error),
      );
}

/// Holds the live connection to a heart-rate sensor and records readings
/// (about one a second) while a workout is running.
final liveHeartProvider = NotifierProvider<LiveHeart, LiveHeartState>(LiveHeart.new);

class LiveHeart extends Notifier<LiveHeartState> {
  StreamSubscription<int>? _sub;
  Timer? _timeout;
  final List<int> _samples = [];
  DateTime? _lastSample;
  bool _recording = false;

  @override
  LiveHeartState build() {
    ref.onDispose(() {
      _timeout?.cancel();
      _sub?.cancel();
    });
    return const LiveHeartState();
  }

  void connect(String id, String name) {
    final service = ref.read(heartRateServiceProvider);
    if (!service.isAvailable || id.isEmpty) return;
    _sub?.cancel();
    _timeout?.cancel();
    state = LiveHeartState(link: HeartLink.connecting, name: name);
    // Give up if nothing arrives: many watches only share heart rate when a
    // broadcast mode is switched on.
    _timeout = Timer(const Duration(seconds: 25), () {
      if (state.link == HeartLink.connecting) {
        _sub?.cancel();
        state = LiveHeartState(
          name: name,
          error: 'No heart rate received. Check that your watch is sharing or broadcasting heart rate.',
        );
      }
    });
    _sub = service.connect(id).listen(
      (bpm) {
        _timeout?.cancel();
        state = LiveHeartState(link: HeartLink.live, bpm: bpm, name: name);
        final now = DateTime.now();
        if (_recording && (_lastSample == null || now.difference(_lastSample!).inMilliseconds >= 900)) {
          _samples.add(bpm);
          _lastSample = now;
        }
      },
      onError: (Object e) {
        _timeout?.cancel();
        state = LiveHeartState(name: name, error: 'The sensor disconnected.');
      },
      onDone: () {
        _timeout?.cancel();
        if (state.link != HeartLink.off) state = LiveHeartState(name: name);
      },
    );
  }

  Future<void> disconnect() async {
    _timeout?.cancel();
    await _sub?.cancel();
    _sub = null;
    state = const LiveHeartState();
  }

  void startRecording() {
    _samples.clear();
    _lastSample = null;
    _recording = true;
  }

  /// Stops recording and returns the readings gathered.
  List<int> stopRecording() {
    _recording = false;
    return List<int>.of(_samples);
  }

  /// Connects to the remembered sensor, if there is one and it is not live.
  void reconnectSaved() {
    final p = ref.read(appProvider).player;
    if (p == null || p.hrDeviceId.isEmpty) return;
    if (state.link != HeartLink.off) return;
    connect(p.hrDeviceId, p.hrDeviceName);
  }
}
