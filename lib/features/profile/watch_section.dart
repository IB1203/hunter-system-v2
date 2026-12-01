import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../domain/heart.dart';
import '../../state/app_controller.dart';
import '../../state/health_service.dart';
import '../../state/heart_rate_service.dart';

/// Everything about connecting a smartwatch or heart-rate sensor.
class WatchSection extends ConsumerWidget {
  const WatchSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final player = ref.watch(appProvider).player!;
    final live = ref.watch(liveHeartProvider);
    final service = ref.watch(heartRateServiceProvider);
    final controller = ref.read(appProvider.notifier);
    final snapshot = ref.watch(watchSnapshotProvider);
    final text = Theme.of(context).textTheme;
    final paired = player.hrDeviceId.isNotEmpty;

    String status() {
      if (!service.isAvailable) return 'Bluetooth is not available on this device.';
      if (live.link == HeartLink.live) return 'Connected to ${live.name}: ${live.bpm} bpm';
      if (live.link == HeartLink.connecting) return 'Connecting to ${live.name}...';
      if (live.error != null) return live.error!;
      return paired ? 'Paired with ${player.hrDeviceName}.' : 'No sensor paired.';
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeading('Watch and sensors'),
        SystemPanel(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Any smartwatch works through your phone\'s health data (turn on Health sync below): '
                'steps, last night\'s sleep and resting heart rate arrive from the watch. '
                'For live heart rate during a workout, pair a watch that shares heart rate '
                'over Bluetooth, or a chest strap or arm band.',
                style: text.bodySmall!.copyWith(color: Hx.textDim, height: 1.4),
              ),
              if (snapshot != null) ...[
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    if (snapshot.sleepMinutes != null)
                      Tag('Slept ${HeartRate.formatSleep(snapshot.sleepMinutes!)}', icon: Icons.bedtime_outlined),
                    if (snapshot.restingHr != null)
                      Tag('Resting ${snapshot.restingHr} bpm', color: Hx.alert, icon: Icons.favorite_border),
                  ],
                ),
              ],
              const Divider(height: 26),
              Row(
                children: [
                  const Icon(Icons.bluetooth, color: Hx.mana),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Heart-rate sensor', style: text.titleMedium),
                        Text(status(), style: text.bodySmall!.copyWith(color: Hx.textDim)),
                      ],
                    ),
                  ),
                ],
              ),
              if (service.isAvailable) ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton(
                        onPressed: () => _pair(context, ref),
                        child: Text(paired ? 'Choose another' : 'Find a sensor'),
                      ),
                    ),
                    if (paired) ...[
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () {
                            ref.read(liveHeartProvider.notifier).disconnect();
                            controller.setHeartDevice('', '');
                          },
                          child: const Text('Forget'),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
              const Divider(height: 26),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Maximum heart rate', style: text.titleMedium),
                        Text('${player.maxHr} bpm. Used for heart-rate zones.',
                            style: text.bodySmall!.copyWith(color: Hx.textDim)),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Estimate from age',
                    icon: const Icon(Icons.calculate_outlined),
                    onPressed: () => _askAge(context, ref),
                  ),
                  IconButton(
                    tooltip: 'Lower maximum heart rate',
                    icon: const Icon(Icons.remove_circle_outline),
                    onPressed: player.maxHr <= 120
                        ? null
                        : () => controller.updatePlayer((p) => p.maxHr -= 1),
                  ),
                  IconButton(
                    tooltip: 'Raise maximum heart rate',
                    icon: const Icon(Icons.add_circle_outline),
                    onPressed: player.maxHr >= 220
                        ? null
                        : () => controller.updatePlayer((p) => p.maxHr += 1),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _askAge(BuildContext context, WidgetRef ref) async {
    final field = TextEditingController();
    final age = await showDialog<int>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('Estimate from age'),
        content: TextField(
          controller: field,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: 'Your age'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(d).pop(), child: const Text('Cancel')),
          FilledButton(
            onPressed: () => Navigator.of(d).pop(int.tryParse(field.text.trim())),
            child: const Text('Estimate'),
          ),
        ],
      ),
    );
    field.dispose();
    if (age == null || age < 5 || age > 110) return;
    ref.read(appProvider.notifier).updatePlayer((p) => p.maxHr = HeartRate.estimateMaxHr(age));
  }

  Future<void> _pair(BuildContext context, WidgetRef ref) async {
    final service = ref.read(heartRateServiceProvider);
    final ok = await service.requestPermissions();
    if (!context.mounted) return;
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Bluetooth permission was not granted. You can allow it in your phone settings.'),
      ));
      return;
    }
    final picked = await showModalBottomSheet<HeartDevice>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const _ScanSheet(),
    );
    if (picked == null) return;
    ref.read(appProvider.notifier).setHeartDevice(picked.id, picked.name);
    ref.read(liveHeartProvider.notifier).connect(picked.id, picked.name);
  }
}

class _ScanSheet extends ConsumerStatefulWidget {
  const _ScanSheet();

  @override
  ConsumerState<_ScanSheet> createState() => _ScanSheetState();
}

class _ScanSheetState extends ConsumerState<_ScanSheet> {
  final Map<String, HeartDevice> _found = {};
  StreamSubscription<HeartDevice>? _sub;
  bool _done = false;

  @override
  void initState() {
    super.initState();
    _sub = ref.read(heartRateServiceProvider).scan().listen(
      (d) {
        if (mounted) setState(() => _found[d.id] = d);
      },
      onError: (Object _) {
        if (mounted) setState(() => _done = true);
      },
      onDone: () {
        if (mounted) setState(() => _done = true);
      },
    );
    // Stop looking after 15 seconds.
    Future<void>.delayed(const Duration(seconds: 15), () {
      _sub?.cancel();
      if (mounted) setState(() => _done = true);
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final devices = _found.values.toList()..sort((a, b) => b.rssi.compareTo(a.rssi));
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 6, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Choose a sensor', style: text.headlineSmall),
            const SizedBox(height: 6),
            Text(
              'Put your watch in heart-rate sharing or broadcast mode (the name varies: '
              '"broadcast heart rate", "HR push", "share heart rate"), or wear a strap, then pick it here.',
              style: text.bodySmall!.copyWith(color: Hx.textDim, height: 1.4),
            ),
            const SizedBox(height: 12),
            if (devices.isEmpty)
              Row(
                children: [
                  if (!_done)
                    const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
                  if (!_done) const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _done ? 'Nothing found. Check the watch setting and try again.' : 'Looking for sensors...',
                      style: text.bodyMedium,
                    ),
                  ),
                ],
              ),
            for (final d in devices)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.favorite, color: Hx.alert),
                title: Text(d.name),
                subtitle: Text('Signal ${d.rssi} dBm', style: text.bodySmall!.copyWith(color: Hx.textDim)),
                onTap: () => Navigator.of(context).pop(d),
              ),
          ],
        ),
      ),
    );
  }
}
