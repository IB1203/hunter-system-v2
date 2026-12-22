import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/motion.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../domain/exercise_catalog.dart';
import '../../domain/extras.dart';
import '../../domain/models.dart';
import '../../state/app_controller.dart';
import '../quests/quest_card.dart';

/// Multi-week plans: follow one and the next session unlocks as you finish.
class PlansScreen extends ConsumerWidget {
  const PlansScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(appProvider);
    final player = state.player!;
    final text = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Plans')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
        children: [
          Text(
            'Follow one plan at a time. Each session unlocks after the daily quest and '
            'moves you one step closer to the goal.',
            style: text.bodyMedium!.copyWith(color: Hx.textDim, height: 1.4),
          ),
          const SizedBox(height: 12),
          for (var i = 0; i < Plans.all.length; i++)
            FadeSlideIn(
              delay: Duration(milliseconds: 60 * i),
              child: Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _PlanCard(plan: Plans.all[i], state: state, active: player.activePlanId == Plans.all[i].id),
              ),
            ),
        ],
      ),
    );
  }
}

class _PlanCard extends ConsumerWidget {
  const _PlanCard({required this.plan, required this.state, required this.active});

  final PlanDef plan;
  final AppState state;
  final bool active;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final player = state.player!;
    final controller = ref.read(appProvider.notifier);
    final done = active ? player.planDone : 0;
    final lock = active ? Extras.planLockReason(state) : null;
    final nextTasks = active && done < plan.sessions ? plan.build(done) : const [];

    return SystemPanel(
      accent: active ? Hx.mana : Hx.line,
      glow: active,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(plan.name, style: text.titleMedium)),
              Tag('${plan.weeks} weeks', icon: Icons.event),
            ],
          ),
          const SizedBox(height: 4),
          Text(plan.summary, style: text.bodySmall!.copyWith(color: Hx.textDim, height: 1.4)),
          if (active) ...[
            const SizedBox(height: 12),
            XpBar(progress: done / plan.sessions, height: 8),
            const SizedBox(height: 4),
            Text('$done of ${plan.sessions} sessions done',
                style: text.bodySmall!.copyWith(color: Hx.textDim)),
            if (nextTasks.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text('Next session', style: text.labelMedium!.copyWith(color: Hx.mana)),
              for (final t in nextTasks)
                Text('${ExerciseCatalog.byId(t.exerciseId).name}: ${t.targetLabel}',
                    style: text.bodySmall),
            ],
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: lock != null
                    ? null
                    : () {
                        final q = controller.enterPlanSession();
                        if (q != null) startWorkout(context, q);
                      },
                child: Text(lock ?? 'Start today\'s session'),
              ),
            ),
            TextButton(
              onPressed: () async {
                final ok = await showDialog<bool>(
                  context: context,
                  builder: (d) => AlertDialog(
                    title: const Text('Stop this plan?'),
                    content: const Text('Your progress in this plan will be cleared.'),
                    actions: [
                      TextButton(onPressed: () => Navigator.of(d).pop(false), child: const Text('Keep going')),
                      FilledButton(onPressed: () => Navigator.of(d).pop(true), child: const Text('Stop')),
                    ],
                  ),
                );
                if (ok == true) controller.stopPlan();
              },
              child: const Text('Stop plan'),
            ),
          ] else ...[
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: () async {
                  if (player.activePlanId.isNotEmpty) {
                    final ok = await showDialog<bool>(
                      context: context,
                      builder: (d) => AlertDialog(
                        title: const Text('Switch plans?'),
                        content: const Text('Your current plan will stop.'),
                        actions: [
                          TextButton(onPressed: () => Navigator.of(d).pop(false), child: const Text('Cancel')),
                          FilledButton(onPressed: () => Navigator.of(d).pop(true), child: const Text('Switch')),
                        ],
                      ),
                    );
                    if (ok != true) return;
                  }
                  controller.startPlan(plan.id);
                },
                child: const Text('Start this plan'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
