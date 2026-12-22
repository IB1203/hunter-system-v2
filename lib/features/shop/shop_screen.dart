import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/game_rules.dart';
import '../../core/motion.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../domain/engine.dart';
import '../../state/app_controller.dart';

/// Spend gold on Streak Shields and XP boosts.
class ShopScreen extends ConsumerWidget {
  const ShopScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final player = ref.watch(appProvider).player;
    final text = Theme.of(context).textTheme;
    if (player == null) return const SizedBox.shrink();

    return Scaffold(
      appBar: AppBar(title: const Text('Armory')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
        children: [
          FadeSlideIn(
            child: SystemPanel(
              accent: Hx.gold,
              glow: true,
              child: Row(
                children: [
                  const Icon(Icons.toll, color: Hx.gold, size: 30),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Gold', style: text.labelMedium!.copyWith(color: Hx.gold)),
                        CountUp(value: player.gold, style: text.headlineMedium),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text('${player.shields} / ${GameRules.maxShields} shields',
                          style: text.bodySmall),
                      Text('${player.boosts} / ${GameRules.maxBoosts} boosts',
                          style: text.bodySmall),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Earn gold from every quest, emergency quests and bosses. '
            'Nothing here costs real money.',
            style: text.bodySmall!.copyWith(color: Hx.textDim, height: 1.4),
          ),
          const SizedBox(height: 12),
          for (var i = 0; i < Engine.shop.length; i++)
            FadeSlideIn(
              delay: Duration(milliseconds: 80 * (i + 1)),
              child: Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _ShopRow(item: Engine.shop[i], index: i),
              ),
            ),
        ],
      ),
    );
  }
}

class _ShopRow extends ConsumerWidget {
  const _ShopRow({required this.item, required this.index});

  final ShopItem item;
  final int index;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final player = ref.watch(appProvider).player!;
    final text = Theme.of(context).textTheme;
    final block = Engine.shopBlockReason(player, item);
    final color = item.id == 'shield' ? Hx.mana : Hx.gold;
    return SystemPanel(
      accent: color,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(item.id == 'shield' ? Icons.shield_outlined : Icons.bolt,
                  color: color, size: 26),
              const SizedBox(width: 10),
              Expanded(child: Text(item.name, style: text.titleMedium)),
              Tag('${item.price} gold', color: Hx.gold, icon: Icons.toll),
            ],
          ),
          const SizedBox(height: 8),
          Text(item.description,
              style: text.bodySmall!.copyWith(color: Hx.textDim, height: 1.4)),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: block != null
                  ? null
                  : () {
                      final ok = ref.read(appProvider.notifier).buy(item.id);
                      ScaffoldMessenger.of(context)
                        ..hideCurrentSnackBar()
                        ..showSnackBar(SnackBar(
                          content: Text(ok ? '${item.name} acquired.' : 'Could not buy that.'),
                        ));
                    },
              child: Text(block ?? 'Buy'),
            ),
          ),
        ],
      ),
    );
  }
}
