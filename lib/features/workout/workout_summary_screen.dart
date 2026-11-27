import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/game_rules.dart';
import '../../core/motion.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../domain/engine.dart';
import '../../domain/models.dart';
import '../../domain/exercise_catalog.dart';
import '../../state/app_controller.dart';

/// Shown once after a quest closes. This is the one place the app spends its
/// animation budget: the XP count and the level-up emblem.
class WorkoutSummaryScreen extends ConsumerWidget {
  const WorkoutSummaryScreen({super.key, required this.result});

  final QuestResult result;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final player = ref.watch(appProvider).player;
    final animate = player?.animations ?? true;
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    final duration = animate && !reduceMotion
        ? const Duration(milliseconds: 1100)
        : Duration.zero;
    final quest = result.quest;
    final bossXp = result.bossDefeated ? GameRules.bossRewardXp : 0;
    final total = quest.xpEarned + result.achievementXp + bossXp;
    final celebrate = result.leveledUp || result.bossDefeated || result.penaltyCleared;
    final full = quest.progress >= 0.999;

    return Scaffold(
      body: Stack(
        children: [
          if (celebrate)
            Positioned.fill(
              child: SparkBurst(
                color: result.penaltyCleared ? Hx.vital : Hx.gold,
              ),
            ),
          _body(context, ref, text, player, duration, animate, reduceMotion, quest, total, full, bossXp),
        ],
      ),
    );
  }

  Widget _body(
    BuildContext context,
    WidgetRef ref,
    TextTheme text,
    Player? player,
    Duration duration,
    bool animate,
    bool reduceMotion,
    Quest quest,
    int total,
    bool full,
    int bossXp,
  ) {
    return SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 28, 20, 20),
                children: [
                  SystemLine(
                    result.penaltyCleared
                        ? 'Curse lifted'
                        : full
                            ? 'Quest complete'
                            : 'Quest closed',
                    center: true,
                    color: result.penaltyCleared ? Hx.vital : Hx.mana,
                  ),
                  const SizedBox(height: 6),
                  Text(quest.title, style: text.headlineMedium, textAlign: TextAlign.center),
                  const SizedBox(height: 22),
                  Center(
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: total.toDouble()),
                      duration: duration,
                      curve: Curves.easeOutCubic,
                      builder: (context, value, _) => Text(
                        total == 0 ? 'No XP' : '+${value.round()} XP',
                        style: text.displaySmall!.copyWith(fontSize: 72, color: Hx.gold),
                      ),
                    ),
                  ),
                  Center(
                    child: Text(
                      '${quest.doneSets} of ${quest.totalSets} sets, '
                      'about ${(quest.minutes * quest.progress).round()} min',
                      style: text.titleSmall!.copyWith(color: Hx.textDim),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      if (quest.avgHr != null)
                        Tag('Avg ${quest.avgHr} bpm', color: Hx.alert, icon: Icons.favorite),
                      if (quest.maxHr != null)
                        Tag('Peak ${quest.maxHr} bpm', color: Hx.alert, icon: Icons.monitor_heart_outlined),
                      if (result.goldEarned > 0)
                        Tag('+${result.goldEarned} gold', color: Hx.gold, icon: Icons.toll),
                      if (result.shieldEarned)
                        const Tag('Streak Shield earned', color: Hx.mana, icon: Icons.shield_outlined),
                      if (result.boostUsed)
                        const Tag('XP boost used', color: Hx.violet, icon: Icons.bolt),
                    ],
                  ),
                  if (result.penaltyCleared) ...[
                    const SizedBox(height: 18),
                    const SystemPanel(
                      accent: Hx.vital,
                      glow: true,
                      child: Text('The penalty is cleared. Your XP is back to normal.'),
                    ),
                  ],
                  if (result.bossName != null && result.bossDamage > 0) ...[
                    const SizedBox(height: 18),
                    SystemPanel(
                      accent: result.bossDefeated ? Hx.gold : Hx.alert,
                      glow: result.bossDefeated,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            result.bossDefeated
                                ? '${result.bossName} defeated'
                                : 'You hit ${result.bossName} for ${result.bossDamage}',
                            style: text.titleMedium,
                          ),
                          const SizedBox(height: 8),
                          TweenAnimationBuilder<double>(
                            tween: Tween(
                              begin: result.bossMaxHp == 0
                                  ? 0
                                  : (result.bossHpLeft + result.bossDamage) / result.bossMaxHp,
                              end: result.bossMaxHp == 0
                                  ? 0
                                  : result.bossHpLeft / result.bossMaxHp,
                            ),
                            duration: duration,
                            curve: Curves.easeOutCubic,
                            builder: (context, v, _) => ClipRRect(
                              borderRadius: BorderRadius.circular(3),
                              child: LinearProgressIndicator(
                                value: v,
                                minHeight: 10,
                                color: Hx.alert,
                                backgroundColor: Colors.black.withValues(alpha: 0.35),
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            result.bossDefeated
                                ? '+${GameRules.bossRewardXp} XP, +${GameRules.bossRewardGold} gold and a Streak Shield.'
                                : '${result.bossHpLeft} / ${result.bossMaxHp} HP left this week.',
                            style: text.bodySmall!.copyWith(color: Hx.textDim),
                          ),
                        ],
                      ),
                    ),
                  ],
                  if (result.leveledUp) ...[
                    const SizedBox(height: 24),
                    TweenAnimationBuilder<double>(
                      tween: Tween(begin: animate && !reduceMotion ? 0.6 : 1.0, end: 1.0),
                      duration: duration,
                      curve: Curves.elasticOut,
                      builder: (context, scale, child) =>
                          Transform.scale(scale: scale, child: child),
                      child: SystemPanel(
                        accent: RankEmblem.colorFor(result.rankAfter.letter),
                        glow: true,
                        child: Row(
                          children: [
                            RankEmblem(
                              letter: result.rankAfter.letter,
                              size: 76,
                              variant: player?.emblem ?? 0,
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  SystemLine(result.rankedUp ? 'Rank up' : 'Level up'),
                                  Text('Level ${result.levelAfter}', style: text.headlineMedium),
                                  Text(
                                    result.rankedUp
                                        ? 'You are now a ${result.rankAfter.letter}-rank hunter '
                                            '(${result.rankAfter.title.toLowerCase()}).'
                                        : 'Up from level ${result.levelBefore}.',
                                    style: text.bodyMedium!.copyWith(color: Hx.textDim),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                  const SectionHeading('Reward breakdown'),
                  SystemPanel(
                    child: Column(
                      children: [
                        _line(text, 'Quest work', '+${result.baseXp} XP'),
                        if (result.streakBonusXp > 0)
                          _line(text, '${result.streak}-day streak bonus',
                              '+${result.streakBonusXp} XP'),
                        if (result.perkXp > 0)
                          _line(text, 'Skill bonus', '+${result.perkXp} XP'),
                        if (result.boostXp > 0)
                          _line(text, 'XP boost', '+${result.boostXp} XP'),
                        if (result.curseCut > 0)
                          _line(text, 'Curse', '-${result.curseCut} XP'),
                        if (bossXp > 0) _line(text, 'Boss defeated', '+$bossXp XP'),
                        for (final a in result.achievements)
                          if (a.xp > 0) _line(text, a.title, '+${a.xp} XP'),
                        const Divider(height: 20),
                        _line(text, 'Active streak',
                            '${result.streak} ${result.streak == 1 ? 'day' : 'days'}'),
                      ],
                    ),
                  ),
                  if (result.achievements.isNotEmpty) ...[
                    const SectionHeading('Achievements unlocked'),
                    for (final a in result.achievements)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: SystemPanel(
                          accent: Hx.gold,
                          child: Row(
                            children: [
                              const Icon(Icons.military_tech, color: Hx.gold, size: 30),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(a.title, style: text.titleMedium),
                                    Text(a.description,
                                        style: text.bodySmall!.copyWith(color: Hx.textDim)),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                  if (quest.personalBests.isNotEmpty) ...[
                    const SectionHeading('Personal bests'),
                    for (final id in quest.personalBests)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Row(
                          children: [
                            const Icon(Icons.trending_up, color: Hx.gold, size: 20),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(ExerciseCatalog.byId(id).name, style: text.titleMedium),
                            ),
                            Text(
                              '${player?.records[id] ?? ''}',
                              style: text.titleMedium!.copyWith(color: Hx.gold),
                            ),
                          ],
                        ),
                      ),
                  ],
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () {
                    ref.read(tabProvider.notifier).go(0);
                    Navigator.of(context).popUntil((route) => route.isFirst);
                  },
                  child: const Text('Return to status'),
                ),
              ),
            ),
          ],
        ),
      );
  }

  Widget _line(TextTheme text, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(child: Text(label, style: text.bodyLarge)),
          Text(value, style: text.titleMedium),
        ],
      ),
    );
  }
}
