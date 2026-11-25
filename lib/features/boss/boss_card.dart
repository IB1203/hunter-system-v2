import 'package:flutter/material.dart';

import '../../core/game_rules.dart';
import '../../core/motion.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../domain/engine.dart';
import '../../domain/models.dart';

/// This week's boss: a health bar that every finished quest chips away at.
class BossCard extends StatelessWidget {
  const BossCard({super.key, required this.boss});

  final BossRaid boss;

  String _timeLeft() {
    final monday = parseDateKey(boss.weekKey);
    final end = DateTime(monday.year, monday.month, monday.day + 7);
    final left = end.difference(DateTime.now());
    if (left.isNegative) return 'Ends now';
    if (left.inDays >= 1) return '${left.inDays}d ${left.inHours % 24}h left';
    return '${left.inHours}h ${left.inMinutes % 60}m left';
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final color = boss.defeated ? Hx.vital : Hx.alert;
    final card = SystemPanel(
      accent: color,
      glow: !boss.defeated,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(boss.defeated ? Icons.emoji_events : Icons.local_fire_department,
                  color: color, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  boss.defeated ? 'Boss defeated' : 'Weekly boss',
                  style: text.labelMedium!.copyWith(color: color),
                ),
              ),
              if (!boss.defeated) Tag(_timeLeft(), icon: Icons.schedule),
            ],
          ),
          const SizedBox(height: 6),
          Text(boss.name, style: text.headlineSmall),
          const SizedBox(height: 12),
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 1, end: boss.hpFraction),
            duration: MotionScope.of(context)
                ? const Duration(milliseconds: 1100)
                : Duration.zero,
            curve: Curves.easeOutCubic,
            builder: (context, v, _) => ClipRRect(
              borderRadius: BorderRadius.circular(3),
              child: Stack(
                children: [
                  Container(height: 12, color: Colors.black.withValues(alpha: 0.35)),
                  FractionallySizedBox(
                    widthFactor: v.clamp(0.0, 1.0),
                    child: Container(
                      height: 12,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [color.withValues(alpha: 0.7), color],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            boss.defeated
                ? 'Rewards claimed. A new boss arrives on Monday.'
                : '${boss.hp} / ${boss.maxHp} HP. Every quest you finish deals '
                    'its XP as damage. Win: +${GameRules.bossRewardXp} XP, '
                    '+${GameRules.bossRewardGold} gold, a Streak Shield.',
            style: text.bodySmall!.copyWith(color: Hx.textDim, height: 1.4),
          ),
        ],
      ),
    );
    return card;
  }
}

String bossTitleFor(Player p) => Engine.titleFor(p);
