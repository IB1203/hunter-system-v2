import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../domain/models.dart';
import '../../state/app_controller.dart';
import '../workout/pre_workout_sheet.dart';
import '../workout/workout_screen.dart';
import 'quest_detail_screen.dart';

Color questColor(Quest q) {
  if (q.isRecovery) return Hx.vital;
  if (q.kind == QuestKind.comeback) return Hx.violet;
  switch (q.kind) {
    case QuestKind.bonus:
      return Hx.gold;
    case QuestKind.emergency:
    case QuestKind.penalty:
      return Hx.alert;
    case QuestKind.gate:
      return Hx.violet;
    case QuestKind.daily:
    case QuestKind.comeback:
      return Hx.mana;
  }
}

String questKindLabel(Quest q) {
  switch (q.kind) {
    case QuestKind.daily:
      return q.isRecovery ? 'Recovery quest' : 'Daily quest';
    case QuestKind.comeback:
      return 'Comeback quest';
    case QuestKind.bonus:
      return 'Bonus quest';
    case QuestKind.emergency:
      return 'Emergency quest';
    case QuestKind.penalty:
      return 'Penalty quest';
    case QuestKind.gate:
      return 'Gate';
  }
}

/// Time left on a timed quest, ticking every second.
class CountdownTag extends StatefulWidget {
  const CountdownTag({super.key, required this.deadline, this.color = Hx.alert});

  final DateTime deadline;
  final Color color;

  @override
  State<CountdownTag> createState() => _CountdownTagState();
}

class _CountdownTagState extends State<CountdownTag> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final left = widget.deadline.difference(DateTime.now());
    if (left.isNegative) return Tag('Expired', color: widget.color, icon: Icons.timer_off);
    final h = left.inHours;
    final m = left.inMinutes % 60;
    final sec = left.inSeconds % 60;
    final label = h > 0
        ? '${h}h ${m.toString().padLeft(2, '0')}m'
        : '${m}m ${sec.toString().padLeft(2, '0')}s';
    return Tag(label, color: widget.color, icon: Icons.timer_outlined);
  }
}

void openQuest(BuildContext context, Quest quest) {
  Navigator.of(context).push(
    MaterialPageRoute<void>(builder: (_) => QuestDetailScreen(questId: quest.id)),
  );
}

/// Opens the workout. Unless the player turned it off, a "Before you start"
/// checklist (equipment and quick settings) comes first.
Future<void> startWorkout(BuildContext context, Quest quest) async {
  final container = ProviderScope.containerOf(context, listen: false);
  final ask = container.read(appProvider).player?.preWorkoutChecklist ?? false;
  var target = quest;
  if (ask) {
    final chosen = await showPreWorkoutSheet(context, quest);
    if (chosen == null || !context.mounted) return;
    if (chosen.id != quest.id) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Your quest was updated for the equipment you have.')),
      );
    }
    target = chosen;
  }
  if (!context.mounted) return;
  Navigator.of(context).push(
    MaterialPageRoute<void>(builder: (_) => WorkoutScreen(questId: target.id)),
  );
}

/// The main quest summary, used on Home and in the Quests tab.
class QuestCard extends StatelessWidget {
  const QuestCard({super.key, required this.quest, this.prominent = false});

  final Quest quest;
  final bool prominent;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final color = questColor(quest);
    final pending = quest.status == QuestStatus.pending;

    return SystemPanel(
      accent: pending ? color : Hx.line,
      glow: prominent && pending,
      onTap: () => openQuest(context, quest),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  questKindLabel(quest),
                  style: text.labelMedium!.copyWith(color: color),
                ),
              ),
              Flexible(
                child: Wrap(
                  alignment: WrapAlignment.end,
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    if (quest.deadlineAt != null && quest.status == QuestStatus.pending)
                      CountdownTag(deadline: quest.deadlineAt!),
                    if (quest.status == QuestStatus.completed)
                      Tag(
                        quest.xpEarned > 0 ? 'Complete  +${quest.xpEarned} XP' : 'Complete',
                        color: Hx.gold,
                        icon: Icons.check,
                      )
                    else if (quest.status == QuestStatus.missed)
                      const Tag('Missed')
                    else
                      Tag(
                        quest.xpReward > 0 ? '+${quest.xpReward} XP' : 'Lifts curse',
                        color: quest.xpReward > 0 ? Hx.gold : Hx.vital,
                      ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(quest.title, style: prominent ? text.headlineMedium : text.headlineSmall),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              Tag('${quest.minutes} min', icon: Icons.schedule),
              Tag('${quest.tasks.length} exercises', icon: Icons.list),
              Tag(quest.focus.label),
            ],
          ),
          if (pending) ...[
            const SizedBox(height: 14),
            if (quest.started) ...[
              XpBar(progress: quest.progress, color: color, height: 8),
              const SizedBox(height: 6),
              Text(
                '${quest.doneSets} of ${quest.totalSets} sets done',
                style: text.bodySmall!.copyWith(color: Hx.textDim),
              ),
              const SizedBox(height: 12),
            ],
            Row(
              children: [
                Expanded(
                  child: FilledButton(
                    onPressed: () => startWorkout(context, quest),
                    child: Text(quest.started ? 'Continue quest' : 'Start quest'),
                  ),
                ),
                const SizedBox(width: 10),
                OutlinedButton(
                  onPressed: () => openQuest(context, quest),
                  child: const Text('Details'),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
