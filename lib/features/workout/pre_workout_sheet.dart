import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../domain/engine.dart';
import '../../domain/exercise_catalog.dart';
import '../../domain/models.dart';
import '../../state/app_controller.dart';

/// The "Before you start" popup. Shows the equipment the quest uses, lets the
/// player tick what they have today (new gear unlocks more exercises), and
/// holds a few quick settings. Returns the quest to open, which can be a
/// rebuilt one if the equipment changed, or null if cancelled.
Future<Quest?> showPreWorkoutSheet(BuildContext context, Quest quest) {
  return showModalBottomSheet<Quest>(
    context: context,
    isScrollControlled: true,
    builder: (_) => _PreWorkoutSheet(questId: quest.id, wasDaily: !quest.isExtra),
  );
}

class _PreWorkoutSheet extends ConsumerStatefulWidget {
  const _PreWorkoutSheet({required this.questId, required this.wasDaily});

  final String questId;
  final bool wasDaily;

  @override
  ConsumerState<_PreWorkoutSheet> createState() => _PreWorkoutSheetState();
}

class _PreWorkoutSheetState extends ConsumerState<_PreWorkoutSheet> {
  late Set<Equipment> _gear;

  @override
  void initState() {
    super.initState();
    _gear = {...?ref.read(appProvider).player?.equipment};
  }

  Quest? _find(AppState s) {
    for (final q in s.today) {
      if (q.id == widget.questId) return q;
    }
    return null;
  }

  void _start() {
    final controller = ref.read(appProvider.notifier);
    final player = ref.read(appProvider).player;
    if (player != null && !_sameSet(_gear, player.equipment)) {
      controller.setEquipment(_gear);
    }
    final state = ref.read(appProvider);
    // A rebuilt daily quest has a new id, so fall back to the current one.
    final target = _find(state) ?? (widget.wasDaily ? state.dailyQuest : null);
    Navigator.of(context).pop(target);
  }

  bool _sameSet(Set<Equipment> a, Set<Equipment> b) =>
      a.length == b.length && a.containsAll(b);

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appProvider);
    final player = state.player;
    final quest = _find(state);
    final text = Theme.of(context).textTheme;
    if (player == null || quest == null) return const SizedBox.shrink();

    final controller = ref.read(appProvider.notifier);
    final used = Engine.equipmentUsedBy(quest);
    final missing = used.difference(_gear);
    final gained = _gear.difference(player.equipment);
    final changed = !_sameSet(_gear, player.equipment);

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.88),
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(20, 6, 20, 20),
          children: [
            Text('Before you start', style: text.headlineSmall),
            const SizedBox(height: 2),
            Text(
              '${quest.title}  |  ${quest.minutes} min  |  ${quest.tasks.length} exercises',
              style: text.bodySmall!.copyWith(color: Hx.textDim),
            ),
            const SectionHeading('Equipment you have today'),
            Text(
              'Tick what is at hand. Got something new? Add it and your quests and '
              'exercise list will use it. Untick gear you do not have and those '
              'exercises are swapped for ones you can do.',
              style: text.bodySmall!.copyWith(color: Hx.textDim, height: 1.4),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final e in Equipment.values)
                  FilterChip(
                    label: Text(e.label),
                    avatar: used.contains(e)
                        ? const Icon(Icons.fitness_center, size: 16)
                        : null,
                    selected: _gear.contains(e),
                    onSelected: (v) => setState(() {
                      v ? _gear.add(e) : _gear.remove(e);
                    }),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            if (used.isNotEmpty)
              Text(
                'This quest uses: ${used.map((e) => e.label).join(', ')}.',
                style: text.bodySmall!.copyWith(color: Hx.text),
              )
            else
              Text(
                'This quest needs no equipment.',
                style: text.bodySmall!.copyWith(color: Hx.textDim),
              ),
            if (missing.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                'You unticked ${missing.map((e) => e.label.toLowerCase()).join(', ')}, '
                'so the exercises that need it will be swapped.',
                style: text.bodySmall!.copyWith(color: Hx.alert, height: 1.35),
              ),
            ] else if (gained.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                'New gear: ${gained.map((e) => e.label.toLowerCase()).join(', ')}. '
                'Your quest will be refreshed to use it'
                '${ref.read(appProvider).dailyQuest?.started ?? false ? ' (exercises you have not started yet)' : ''}.',
                style: text.bodySmall!.copyWith(color: Hx.vital, height: 1.35),
              ),
            ],
            const SectionHeading('Quick settings'),
            SystemPanel(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
              child: Column(
                children: [
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text('Vibration', style: text.titleSmall),
                    subtitle: Text('A buzz when a set or rest ends.',
                        style: text.bodySmall!.copyWith(color: Hx.textDim)),
                    value: player.haptics,
                    onChanged: (v) => controller.updatePlayer((p) => p.haptics = v),
                  ),
                  const Divider(),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text('Animations', style: text.titleSmall),
                    subtitle: Text('Motion and exercise demonstrations.',
                        style: text.bodySmall!.copyWith(color: Hx.textDim)),
                    value: player.animations,
                    onChanged: (v) => controller.updatePlayer((p) => p.animations = v),
                  ),
                  const Divider(),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text('Show this before every quest', style: text.titleSmall),
                    subtitle: Text('You can change it any time in Profile.',
                        style: text.bodySmall!.copyWith(color: Hx.textDim)),
                    value: player.preWorkoutChecklist,
                    onChanged: (v) =>
                        controller.updatePlayer((p) => p.preWorkoutChecklist = v),
                  ),
                ],
              ),
            ),
            if (quest.tasks.isNotEmpty) ...[
              const SectionHeading('Exercises today'),
              for (final t in quest.tasks)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Row(
                    children: [
                      Icon(
                        _ok(t) ? Icons.check_circle_outline : Icons.swap_horiz,
                        size: 18,
                        color: _ok(t) ? Hx.vital : Hx.alert,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(ExerciseCatalog.byId(t.exerciseId).name,
                            style: text.bodyMedium),
                      ),
                      Text(
                        ExerciseCatalog.byId(t.exerciseId).equipmentLabel,
                        style: text.bodySmall!.copyWith(color: Hx.textDim),
                      ),
                    ],
                  ),
                ),
            ],
            const SizedBox(height: 18),
            FilledButton(
              onPressed: _start,
              child: Text(changed
                  ? 'Update and ${quest.started ? 'continue' : 'start'}'
                  : quest.started
                      ? 'Continue workout'
                      : 'Start workout'),
            ),
            const SizedBox(height: 6),
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Not now'),
            ),
          ],
        ),
      ),
    );
  }

  /// Whether the exercise can be done with the gear ticked in the sheet.
  bool _ok(QuestTask t) => ExerciseCatalog.byId(t.exerciseId).equipment.every(_gear.contains);
}
