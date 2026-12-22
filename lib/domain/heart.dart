import 'dart:math';

/// Heart-rate helpers. Pure Dart so they can be tested without a watch.
class HeartRate {
  const HeartRate._();

  static const int defaultMaxHr = 190;

  /// Reads a Bluetooth "Heart Rate Measurement" packet (characteristic 0x2A37),
  /// the open standard that watches, chest straps and arm bands use.
  /// Returns beats per minute, or null if the packet is empty or implausible.
  static int? parseMeasurement(List<int> data) {
    if (data.length < 2) return null;
    final flags = data[0];
    final sixteenBit = flags & 0x01 != 0;
    final int bpm;
    if (sixteenBit) {
      if (data.length < 3) return null;
      bpm = data[1] | (data[2] << 8);
    } else {
      bpm = data[1];
    }
    return bpm >= 20 && bpm <= 250 ? bpm : null;
  }

  /// A common rough estimate of maximum heart rate from age.
  static int estimateMaxHr(int age) => (220 - age).clamp(120, 220);

  /// Zone 1 (easy) to 5 (all out) as a share of max heart rate. 0 if no reading.
  static int zoneFor(int bpm, int maxHr) {
    if (bpm <= 0 || maxHr <= 0) return 0;
    final pct = bpm / maxHr;
    if (pct < 0.60) return 1;
    if (pct < 0.70) return 2;
    if (pct < 0.80) return 3;
    if (pct < 0.90) return 4;
    return 5;
  }

  static String zoneName(int zone) {
    switch (zone) {
      case 1:
        return 'Easy';
      case 2:
        return 'Light';
      case 3:
        return 'Moderate';
      case 4:
        return 'Hard';
      case 5:
        return 'Peak';
      default:
        return 'No reading';
    }
  }

  /// Summarises one reading per second. Null when there are too few readings
  /// to say anything useful.
  static HeartSummary? summarize(List<int> bpms, int maxHr) {
    final valid = bpms.where((b) => b >= 20 && b <= 250).toList();
    if (valid.length < 10) return null;
    final zones = <int, int>{};
    for (final b in valid) {
      final z = zoneFor(b, maxHr);
      zones[z] = (zones[z] ?? 0) + 1;
    }
    return HeartSummary(
      avg: (valid.reduce((a, b) => a + b) / valid.length).round(),
      max: valid.reduce(max),
      min: valid.reduce(min),
      samples: valid.length,
      secondsInZone: zones,
    );
  }

  /// A plain-language note about last night's sleep, from a watch.
  static SleepNote sleepNote(int minutes) {
    if (minutes >= 420) return SleepNote.good;
    if (minutes >= 360) return SleepNote.okay;
    return SleepNote.short;
  }

  static String formatSleep(int minutes) => '${minutes ~/ 60} h ${minutes % 60} min';
}

enum SleepNote { good, okay, short }

class HeartSummary {
  const HeartSummary({
    required this.avg,
    required this.max,
    required this.min,
    required this.samples,
    required this.secondsInZone,
  });

  final int avg;
  final int max;
  final int min;
  final int samples;
  final Map<int, int> secondsInZone;
}

/// What the phone's health store knows from the watch.
class WatchSnapshot {
  const WatchSnapshot({this.sleepMinutes, this.restingHr});

  final int? sleepMinutes;
  final int? restingHr;

  bool get hasAny => sleepMinutes != null || restingHr != null;
}
