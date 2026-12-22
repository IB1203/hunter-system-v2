import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/exercise_figure.dart';
import '../../core/game_rules.dart';
import '../../core/motion.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../domain/engine.dart';
import '../../domain/exercise_catalog.dart';
import '../../domain/models.dart';
import '../../domain/programs.dart';
import '../../domain/quest_generator.dart';
import '../../state/app_controller.dart';
import '../quests/quest_card.dart';

const _icons = <IconData>[
  Icons.chair_alt_outlined,
  Icons.wb_twilight,
  Icons.bolt,
  Icons.shield_outlined,
  Icons.directions_run,
  Icons.fitness_center,
  Icons.hardware,
  Icons.nights_stay_outlined,
];

/// Gates: ready-made home workouts, unlocked once the daily quest is done.
class GatesScreen extends ConsumerWidget {
  const GatesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(appProvider);
    final text = Theme.of(context).textTheme;
    final player = state.player;
    if (player == null) return const SizedBox.shrink();

    return Scaffold(
      appBar: AppBar(title: const Text('Gates')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
        children: [
          Text(
            'Short home workouts sized to you. Clear the daily quest to open them, '
            'up to ${GameRules.maxGatesPerDay} a day. They pay a little less XP than the main quest.',
            style: text.bodyMedium!.copyWith(color: Hx.textDim, height: 1.4),
          ),
          const SizedBox(height: 14),
          for (var i = 0; i < Programs.all.length; i++)
            FadeSlideIn(
              delay: Duration(milliseconds: 60 * i),
              child: Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _GateCard(program: Programs.all[i], state: state),
              ),
            ),
        ],
      ),
    );
  }
}

class _GateCard extends ConsumerWidget {
  const _GateCard({required this.program, required this.state});

  final Program program;
  final AppState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final lock = Engine.gateLockReason(state, program);
    final locked = lock != null;
    final color = locked ? Hx.textDim : Hx.violet;
    return SystemPanel(
      accent: locked ? Hx.line : Hx.violet,
      glow: !locked,
      onTap: () => _showGate(context, ref, program, lock),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: color.withValues(alpha: 0.5)),
            ),
            child: Icon(_icons[program.icon % _icons.length], color: color),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(program.name, style: text.titleMedium),
                const SizedBox(height: 2),
                Text(
                  lock ?? program.tagline,
                  style: text.bodySmall!.copyWith(
                    color: locked ? Hx.textDim : Hx.text.withValues(alpha: 0.8),
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
          Icon(locked ? Icons.lock_outline : Icons.chevron_right, color: color),
        ],
      ),
    );
  }
}

Future<void> _showGate(
  BuildContext context,
  WidgetRef ref,
  Program program,
  String? lock,
) {
  final player = ref.read(appProvider).player!;
  final preview = QuestGenerator.fromProgram(
    player: player,
    program: program,
    date: todayKey(),
  );
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (sheetContext) {
      final text = Theme.of(sheetContext).textTheme;
      return SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(sheetContext).size.height * 0.85,
          ),
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
            children: [
              Text(program.name, style: text.headlineSmall),
              const SizedBox(height: 4),
              Text(program.tagline, style: text.bodyMedium!.copyWith(color: Hx.textDim)),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  Tag('${preview.minutes} min', icon: Icons.schedule),
                  Tag('+${preview.xpReward} XP', color: Hx.gold),
                  Tag(program.focus.label),
                ],
              ),
              const SizedBox(height: 12),
              for (final t in preview.tasks)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      ExerciseFigure(
                        exercise: ExerciseCatalog.byId(t.exerciseId),
                        size: 56,
                        framed: true,
                        playing: false,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(ExerciseCatalog.byId(t.exerciseId).name,
                                style: text.titleSmall),
                            Text(
                              t.targetLabel,
                              style: text.bodySmall!.copyWith(color: Hx.textDim),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 14),
              if (lock != null)
                Text(lock, style: text.bodyMedium!.copyWith(color: Hx.alert))
              else
                FilledButton(
                  onPressed: () {
                    final quest = ref.read(appProvider.notifier).enterGate(program.id);
                    Navigator.of(sheetContext).pop();
                    if (quest != null) startWorkout(context, quest);
                  },
                  child: const Text('Enter the gate'),
                ),
            ],
          ),
        ),
      );
    },
  );
}
