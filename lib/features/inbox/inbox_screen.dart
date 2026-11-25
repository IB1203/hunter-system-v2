import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/motion.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../domain/models.dart';
import '../../state/app_controller.dart';

IconData alertIcon(AlertKind k) {
  switch (k) {
    case AlertKind.info:
      return Icons.info_outline;
    case AlertKind.quest:
      return Icons.flag_outlined;
    case AlertKind.reward:
      return Icons.workspace_premium_outlined;
    case AlertKind.penalty:
      return Icons.warning_amber_rounded;
    case AlertKind.danger:
      return Icons.notification_important_outlined;
    case AlertKind.boss:
      return Icons.local_fire_department_outlined;
  }
}

Color alertColor(AlertKind k) {
  switch (k) {
    case AlertKind.info:
      return Hx.mana;
    case AlertKind.quest:
      return Hx.mana;
    case AlertKind.reward:
      return Hx.gold;
    case AlertKind.penalty:
      return Hx.alert;
    case AlertKind.danger:
      return Hx.alert;
    case AlertKind.boss:
      return Hx.violet;
  }
}

String timeAgo(String iso) {
  final t = DateTime.tryParse(iso);
  if (t == null) return '';
  final d = DateTime.now().difference(t);
  if (d.inMinutes < 1) return 'now';
  if (d.inMinutes < 60) return '${d.inMinutes}m ago';
  if (d.inHours < 24) return '${d.inHours}h ago';
  if (d.inDays < 7) return '${d.inDays}d ago';
  return '${t.day}/${t.month}';
}

/// Every message the System has sent, newest first.
class InboxScreen extends ConsumerStatefulWidget {
  const InboxScreen({super.key});

  @override
  ConsumerState<InboxScreen> createState() => _InboxScreenState();
}

class _InboxScreenState extends ConsumerState<InboxScreen> {
  Timer? _markRead;

  @override
  void initState() {
    super.initState();
    // Leave the unread dots visible for a moment before clearing them.
    _markRead = Timer(const Duration(milliseconds: 1400), () {
      if (mounted) ref.read(appProvider.notifier).markAlertsRead();
    });
  }

  @override
  void dispose() {
    _markRead?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final alerts = ref.watch(appProvider).alerts;
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('System messages'),
        actions: [
          if (alerts.isNotEmpty)
            TextButton(
              onPressed: () => ref.read(appProvider.notifier).clearAlerts(),
              child: const Text('Clear'),
            ),
        ],
      ),
      body: alerts.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Text(
                  'No messages. The System will write here when a quest arrives, '
                  'an emergency opens or a penalty lands.',
                  textAlign: TextAlign.center,
                  style: text.bodyMedium!.copyWith(color: Hx.textDim, height: 1.4),
                ),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
              itemCount: alerts.length,
              itemBuilder: (context, i) {
                final a = alerts[i];
                final color = alertColor(a.kind);
                return FadeSlideIn(
                  delay: Duration(milliseconds: 40 * (i < 12 ? i : 12)),
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: SystemPanel(
                      accent: a.read ? Hx.line : color,
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(alertIcon(a.kind), color: color, size: 22),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(child: Text(a.title, style: text.titleSmall)),
                                    if (!a.read)
                                      Container(
                                        width: 8,
                                        height: 8,
                                        decoration:
                                            BoxDecoration(color: color, shape: BoxShape.circle),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 3),
                                Text(a.body,
                                    style: text.bodySmall!
                                        .copyWith(color: Hx.textDim, height: 1.4)),
                                const SizedBox(height: 4),
                                Text(timeAgo(a.at),
                                    style: text.labelSmall!.copyWith(color: Hx.textDim)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
    );
  }
}
