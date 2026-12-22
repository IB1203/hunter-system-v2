import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter_reactive_ble/flutter_reactive_ble.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';

import '../domain/heart.dart';
import 'app_controller.dart';

/// A Bluetooth heart-rate sensor found nearby.
class HeartDevice {
  const HeartDevice({required this.id, required this.name, required this.rssi});

  final String id;
  final String name;
  final int rssi;
}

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

/// Uses flutter_reactive_ble (BSD licensed) and the standard Bluetooth Heart
/// Rate service (0x180D) and measurement characteristic (0x2A37).
class ReactiveHeartRateService implements HeartRateService {
  final FlutterReactiveBle _ble = FlutterReactiveBle();

  static final Uuid _service = Uuid.parse('0000180d-0000-1000-8000-00805f9b34fb');
  static final Uuid _measurement = Uuid.parse('00002a37-0000-1000-8000-00805f9b34fb');

  @override
  bool get isAvailable => !kIsWeb && (Platform.isAndroid || Platform.isIOS);

  @override
  Future<bool> requestPermissions() async {
    if (!isAvailable) return false;
    try {
      if (Platform.isIOS) return (await Permission.bluetooth.request()).isGranted;
      final scan = await Permission.bluetoothScan.request();
      final connect = await Permission.bluetoothConnect.request();
      final location = await Permission.locationWhenInUse.request();
      // Android 12+ needs scan and connect; older versions need location.
      return (scan.isGranted && connect.isGranted) || location.isGranted;
    } catch (e) {
      debugPrint('Bluetooth permission failed: $e');
      return false;
    }
  }

  @override
  Stream<HeartDevice> scan() => _ble
      .scanForDevices(withServices: [_service], scanMode: ScanMode.lowLatency)
      .map((d) => HeartDevice(
            id: d.id,
            name: d.name.isEmpty ? 'Heart-rate sensor' : d.name,
            rssi: d.rssi,
          ));

  @override
  Stream<int> connect(String deviceId) {
    final out = StreamController<int>();
    StreamSubscription<List<int>>? data;
    StreamSubscription<ConnectionStateUpdate>? link;
    link = _ble
        .connectToDevice(id: deviceId, connectionTimeout: const Duration(seconds: 15))
        .listen(
      (update) {
        if (update.connectionState == DeviceConnectionState.connected) {
          data ??= _ble
              .subscribeToCharacteristic(QualifiedCharacteristic(
                serviceId: _service,
                characteristicId: _measurement,
                deviceId: deviceId,
              ))
              .listen(
            (bytes) {
              final bpm = HeartRate.parseMeasurement(bytes);
              if (bpm != null && !out.isClosed) out.add(bpm);
            },
            onError: (Object e) {
              if (!out.isClosed) out.addError(e);
            },
          );
        } else if (update.connectionState == DeviceConnectionState.disconnected) {
          if (!out.isClosed) out.close();
        }
      },
      onError: (Object e) {
        if (!out.isClosed) out.addError(e);
      },
    );
    out.onCancel = () async {
      await data?.cancel();
      await link?.cancel();
    };
    return out.stream;
  }
}

final heartRateServiceProvider = Provider<HeartRateService>((ref) => ReactiveHeartRateService());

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

  List<int> stopRecording() {
    _recording = false;
    return List<int>.of(_samples);
  }

  void reconnectSaved() {
    final p = ref.read(appProvider).player;
    if (p == null || p.hrDeviceId.isEmpty) return;
    if (state.link != HeartLink.off) return;
    connect(p.hrDeviceId, p.hrDeviceName);
  }
}
