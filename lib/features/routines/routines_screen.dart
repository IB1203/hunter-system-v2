import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/motion.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../domain/exercise_catalog.dart';
import '../../domain/extras.dart';
import '../../domain/models.dart';
import '../../domain/tracking_models.dart';
import '../../state/app_controller.dart';
import '../quests/quest_card.dart';

/// The player's own saved workouts.
class RoutinesScreen extends ConsumerWidget {
  const RoutinesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(appProvider);
    final text = Theme.of(context).textTheme;
    final lock = Extras.extraLockReason(state);

    return Scaffold(
      appBar: AppBar(title: const Text('My routines')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
        children: [
          Text(
            'Build your own workout: pick exercises, sets and reps. Run it after the '
            'daily quest like a gate.',
            style: text.bodyMedium!.copyWith(color: Hx.textDim, height: 1.4),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const RoutineBuilderScreen()),
            ),
            icon: const Icon(Icons.add),
            label: const Text('New routine'),
          ),
          const SizedBox(height: 12),
          if (state.routines.isEmpty)
            Padding(
              padding: const EdgeInsets.all(24),
              child: Text('No routines yet.',
                  textAlign: TextAlign.center,
                  style: text.bodyMedium!.copyWith(color: Hx.textDim)),
            ),
          for (var i = 0; i < state.routines.length; i++)
            FadeSlideIn(
              delay: Duration(milliseconds: 60 * i),
              child: Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _RoutineCard(routine: state.routines[i], lock: lock),
              ),
            ),
        ],
      ),
    );
  }
}

class _RoutineCard extends ConsumerWidget {
  const _RoutineCard({required this.routine, required this.lock});

  final Routine routine;
  final String? lock;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final controller = ref.read(appProvider.notifier);
    return SystemPanel(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(routine.name, style: text.titleMedium)),
              IconButton(
                tooltip: 'Edit',
                icon: const Icon(Icons.edit_outlined),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => RoutineBuilderScreen(existing: routine)),
                ),
              ),
              IconButton(
                tooltip: 'Delete',
                icon: const Icon(Icons.delete_outline),
                onPressed: () async {
                  final ok = await showDialog<bool>(
                    context: context,
                    builder: (d) => AlertDialog(
                      title: Text('Delete "${routine.name}"?'),
                      actions: [
                        TextButton(onPressed: () => Navigator.of(d).pop(false), child: const Text('Keep')),
                        FilledButton(onPressed: () => Navigator.of(d).pop(true), child: const Text('Delete')),
                      ],
                    ),
                  );
                  if (ok == true) controller.deleteRoutine(routine.id);
                },
              ),
            ],
          ),
          for (final item in routine.items)
            Text(
              '${ExerciseCatalog.byId(item.exerciseId).name}  ${item.sets} x '
              '${item.target}${ExerciseCatalog.byId(item.exerciseId).tracking == Tracking.seconds ? ' s' : ''}',
              style: text.bodySmall!.copyWith(color: Hx.textDim),
            ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: lock != null || routine.items.isEmpty
                  ? null
                  : () {
                      final q = controller.enterRoutine(routine.id);
                      if (q != null) startWorkout(context, q);
                    },
              child: Text(routine.items.isEmpty ? 'Add exercises first' : lock ?? 'Start routine'),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Builder
// ---------------------------------------------------------------------------

class RoutineBuilderScreen extends ConsumerStatefulWidget {
  const RoutineBuilderScreen({super.key, this.existing});

  final Routine? existing;

  @override
  ConsumerState<RoutineBuilderScreen> createState() => _RoutineBuilderState();
}

class _RoutineBuilderState extends ConsumerState<RoutineBuilderScreen> {
  late final TextEditingController _name;
  late final List<RoutineItem> _items;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.existing?.name ?? '');
    _items = [
      for (final i in widget.existing?.items ?? const <RoutineItem>[])
        RoutineItem(exerciseId: i.exerciseId, sets: i.sets, target: i.target),
    ];
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _add() async {
    final picked = await showModalBottomSheet<Exercise>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const _ExercisePicker(),
    );
    if (picked == null) return;
    setState(() => _items.add(RoutineItem(
          exerciseId: picked.id,
          sets: 3,
          target: picked.tracking == Tracking.seconds ? 30 : 10,
        )));
  }

  void _save() {
    final name = _name.text.trim();
    if (name.isEmpty || _items.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Give your routine a name and add at least one exercise.')),
      );
      return;
    }
    ref.read(appProvider.notifier).saveRoutine(Routine(
          id: widget.existing?.id ?? Extras.newRoutineId(),
          name: name,
          items: _items,
        ));
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.existing == null ? 'New routine' : 'Edit routine'),
        actions: [TextButton(onPressed: _save, child: const Text('Save'))],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
        children: [
          TextField(
            controller: _name,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(labelText: 'Routine name'),
          ),
          const SizedBox(height: 14),
          for (var i = 0; i < _items.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _ItemEditor(
                item: _items[i],
                onChanged: () => setState(() {}),
                onRemove: () => setState(() => _items.removeAt(i)),
              ),
            ),
          OutlinedButton.icon(
            onPressed: _add,
            icon: const Icon(Icons.add),
            label: const Text('Add exercise'),
          ),
          const SizedBox(height: 10),
          Text(
            'Gear you do not have is swapped for a similar exercise when you start.',
            style: text.bodySmall!.copyWith(color: Hx.textDim),
          ),
        ],
      ),
    );
  }
}

class _ItemEditor extends StatelessWidget {
  const _ItemEditor({required this.item, required this.onChanged, required this.onRemove});

  final RoutineItem item;
  final VoidCallback onChanged;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final e = ExerciseCatalog.byId(item.exerciseId);
    final timed = e.tracking == Tracking.seconds;
    Widget stepper(String label, int value, void Function(int) set, {int step = 1, int min = 1}) {
      return Expanded(
        child: Column(
          children: [
            Text(label, style: text.labelSmall!.copyWith(color: Hx.textDim)),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  tooltip: 'Less $label',
                  icon: const Icon(Icons.remove_circle_outline),
                  onPressed: value - step < min ? null : () { set(value - step); onChanged(); },
                ),
                Text('$value', style: text.titleMedium),
                IconButton(
                  tooltip: 'More $label',
                  icon: const Icon(Icons.add_circle_outline),
                  onPressed: () { set(value + step); onChanged(); },
                ),
              ],
            ),
          ],
        ),
      );
    }

    return SystemPanel(
      padding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(child: Text(e.name, style: text.titleSmall)),
              IconButton(
                tooltip: 'Remove ${e.name}',
                icon: const Icon(Icons.close),
                onPressed: onRemove,
              ),
            ],
          ),
          Row(
            children: [
              stepper('Sets', item.sets, (v) => item.sets = v),
              stepper(timed ? 'Seconds' : 'Reps', item.target, (v) => item.target = v,
                  step: timed ? 5 : 1),
            ],
          ),
        ],
      ),
    );
  }
}

class _ExercisePicker extends ConsumerStatefulWidget {
  const _ExercisePicker();

  @override
  ConsumerState<_ExercisePicker> createState() => _ExercisePickerState();
}

class _ExercisePickerState extends ConsumerState<_ExercisePicker> {
  String _query = '';
  bool _mine = true;

  @override
  Widget build(BuildContext context) {
    final player = ref.watch(appProvider).player!;
    final text = Theme.of(context).textTheme;
    final q = _query.trim().toLowerCase();
    final results = ExerciseCatalog.all.where((e) {
      if (_mine && !e.equipment.every(player.equipment.contains)) return false;
      if (q.isEmpty) return true;
      return e.name.toLowerCase().contains(q) || e.muscles.toLowerCase().contains(q);
    }).toList();

    return SafeArea(
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.8,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 6, 20, 0),
          child: Column(
            children: [
              TextField(
                autofocus: false,
                onChanged: (v) => setState(() => _query = v),
                decoration: const InputDecoration(
                  hintText: 'Search exercises',
                  prefixIcon: Icon(Icons.search),
                ),
              ),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerLeft,
                child: FilterChip(
                  label: const Text('Only gear I have'),
                  selected: _mine,
                  onSelected: (v) => setState(() => _mine = v),
                ),
              ),
              Expanded(
                child: ListView.builder(
                  itemCount: results.length,
                  itemBuilder: (context, i) {
                    final e = results[i];
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(e.name, style: text.titleSmall),
                      subtitle: Text('${e.muscles}  |  ${e.equipmentLabel}',
                          style: text.bodySmall!.copyWith(color: Hx.textDim)),
                      onTap: () => Navigator.of(context).pop(e),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
