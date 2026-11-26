import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/motion.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../domain/extras.dart';
import '../../state/app_controller.dart';

const _perkIcons = <IconData>[
  Icons.bolt,
  Icons.toll,
  Icons.shield_outlined,
  Icons.self_improvement,
  Icons.local_fire_department_outlined,
  Icons.directions_walk,
];

/// Spend skill points (one per level) on small permanent bonuses.
class SkillsScreen extends ConsumerWidget {
  const SkillsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final player = ref.watch(appProvider).player!;
    final controller = ref.read(appProvider.notifier);
    final text = Theme.of(context).textTheme;
    final free = Perks.free(player);

    return Scaffold(
      appBar: AppBar(title: const Text('Skills')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
        children: [
          FadeSlideIn(
            child: SystemPanel(
              accent: Hx.gold,
              glow: free > 0,
              child: Row(
                children: [
                  const Icon(Icons.auto_awesome, color: Hx.gold, size: 30),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        CountUp(value: free, suffix: free == 1 ? ' skill point' : ' skill points', style: text.titleLarge),
                        Text('You earn one every level. ${Perks.spent(player)} spent so far.',
                            style: text.bodySmall!.copyWith(color: Hx.textDim)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          for (var i = 0; i < Perks.all.length; i++)
            FadeSlideIn(
              delay: Duration(milliseconds: 70 * (i + 1)),
              child: Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _PerkCard(perk: Perks.all[i]),
              ),
            ),
          const SizedBox(height: 4),
          OutlinedButton.icon(
            onPressed: player.perks.isEmpty
                ? null
                : () {
                    final ok = controller.resetPerks();
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                      content: Text(ok
                          ? 'Skills reset. Every point is refunded.'
                          : 'Resetting costs ${Perks.resetCost} gold.'),
                    ));
                  },
            icon: const Icon(Icons.restart_alt),
            label: Text('Reset skills (${Perks.resetCost} gold)'),
          ),
        ],
      ),
    );
  }
}

class _PerkCard extends ConsumerWidget {
  const _PerkCard({required this.perk});

  final Perk perk;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final player = ref.watch(appProvider).player!;
    final text = Theme.of(context).textTheme;
    final rank = Perks.rank(player, perk.id);
    final can = Perks.canUpgrade(player, perk.id);
    return SystemPanel(
      accent: rank > 0 ? Hx.mana : Hx.line,
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Icon(_perkIcons[perk.icon % _perkIcons.length], color: Hx.mana, size: 26),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(perk.name, style: text.titleMedium),
                Text(perk.description, style: text.bodySmall!.copyWith(color: Hx.textDim)),
                const SizedBox(height: 6),
                Semantics(
                  label: 'Rank $rank of ${perk.maxRank}',
                  child: Row(
                    children: [
                      for (var i = 0; i < perk.maxRank; i++)
                        Container(
                          width: 14,
                          height: 6,
                          margin: const EdgeInsets.only(right: 4),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(3),
                            color: i < rank ? Hx.mana : Colors.white.withValues(alpha: 0.18),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          IconButton.filled(
            tooltip: 'Upgrade ${perk.name}',
            onPressed: can ? () => ref.read(appProvider.notifier).upgradePerk(perk.id) : null,
            icon: const Icon(Icons.add),
          ),
        ],
      ),
    );
  }
}
