import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/exercise_figure.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../domain/body_parts.dart';
import '../../domain/exercise_catalog.dart';
import '../../domain/models.dart';
import '../../state/app_controller.dart';
import 'exercise_detail_screen.dart';

class LibraryScreen extends ConsumerStatefulWidget {
  const LibraryScreen({super.key});

  @override
  ConsumerState<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends ConsumerState<LibraryScreen> {
  String _query = '';
  ExerciseCategory? _category;
  bool _onlyMine = false;
  bool _noGear = false;
  bool _lowImpact = false;
  bool _absGoal = false;
  BodyPart? _part;
  int? _level; // 1 beginner, 2 intermediate, 3 advanced

  bool get _filtered =>
      _category != null || _onlyMine || _noGear || _lowImpact || _absGoal || _part != null || _level != null;

  void _clear() => setState(() {
        _category = null;
        _onlyMine = false;
        _noGear = false;
        _lowImpact = false;
        _absGoal = false;
        _part = null;
        _level = null;
      });

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final player = ref.watch(appProvider).player;
    final q = _query.trim().toLowerCase();

    final results = ExerciseCatalog.all.where((e) {
      if (_category != null && e.category != _category) return false;
      if (_onlyMine && player != null) {
        if (!player.equipment.containsAll(e.equipment)) return false;
        if (e.stresses.intersection(player.limitations).isNotEmpty) return false;
      }
      if (_noGear && e.equipment.isNotEmpty) return false;
      if (_lowImpact && e.impact != Impact.low) return false;
      if (_level != null && e.difficulty != _level) return false;
      if (_absGoal && !BodyParts.isAbsOrFatBurn(e)) return false;
      if (_part != null && !BodyParts.of(e).contains(_part)) return false;
      if (q.isEmpty) return true;
      return e.name.toLowerCase().contains(q) ||
          e.muscles.toLowerCase().contains(q) ||
          e.pattern.label.toLowerCase().contains(q);
    }).toList()
      ..sort((a, b) => a.name.compareTo(b.name));

    final showNote = _absGoal || _part == BodyPart.abs || _part == BodyPart.obliques;

    return Scaffold(
      appBar: AppBar(title: const Text('Exercise library')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
            child: TextField(
              onChanged: (v) => setState(() => _query = v),
              decoration: const InputDecoration(
                hintText: 'Search by name or muscle',
                prefixIcon: Icon(Icons.search),
                isDense: true,
              ),
            ),
          ),
          SizedBox(
            height: 46,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              children: [
                ChoiceChip(
                  label: const Text('All types'),
                  selected: _category == null,
                  showCheckmark: false,
                  onSelected: (_) => setState(() => _category = null),
                ),
                for (final c in ExerciseCategory.values) ...[
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: Text(c.label),
                    selected: _category == c,
                    showCheckmark: false,
                    onSelected: (_) => setState(() => _category = _category == c ? null : c),
                  ),
                ],
              ],
            ),
          ),
          SizedBox(
            height: 46,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              children: [
                ChoiceChip(
                  avatar: const Icon(Icons.local_fire_department_outlined, size: 18),
                  label: const Text('Abs and belly fat'),
                  selected: _absGoal,
                  showCheckmark: false,
                  onSelected: (v) => setState(() => _absGoal = v),
                ),
                for (final b in BodyPart.values) ...[
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: Text(b.label),
                    selected: _part == b,
                    showCheckmark: false,
                    onSelected: (_) => setState(() => _part = _part == b ? null : b),
                  ),
                ],
              ],
            ),
          ),
          SizedBox(
            height: 46,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              children: [
                for (final entry in const [(1, 'Beginner'), (2, 'Intermediate'), (3, 'Advanced')]) ...[
                  ChoiceChip(
                    label: Text(entry.$2),
                    selected: _level == entry.$1,
                    showCheckmark: false,
                    onSelected: (_) => setState(() => _level = _level == entry.$1 ? null : entry.$1),
                  ),
                  const SizedBox(width: 8),
                ],
                FilterChip(
                  label: const Text('Low impact'),
                  selected: _lowImpact,
                  onSelected: (v) => setState(() => _lowImpact = v),
                ),
                const SizedBox(width: 8),
                FilterChip(
                  label: const Text('No equipment'),
                  selected: _noGear,
                  onSelected: (v) => setState(() => _noGear = v),
                ),
                const SizedBox(width: 8),
                FilterChip(
                  label: const Text('Suits me'),
                  selected: _onlyMine,
                  onSelected: (v) => setState(() => _onlyMine = v),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Expanded(
            child: results.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Text(
                        'No exercises match. Try a shorter search or clear the filters.',
                        textAlign: TextAlign.center,
                        style: text.bodyLarge!.copyWith(color: Hx.textDim),
                      ),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(20, 6, 20, 24),
                    itemCount: results.length + (showNote ? 2 : 1),
                    itemBuilder: (context, i) {
                      if (i == 0) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  '${results.length} exercises',
                                  style: text.labelMedium!.copyWith(color: Hx.textDim),
                                ),
                              ),
                              if (_filtered)
                                TextButton(onPressed: _clear, child: const Text('Clear filters')),
                            ],
                          ),
                        );
                      }
                      if (showNote && i == 1) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: SystemPanel(
                            accent: Hx.mana,
                            padding: const EdgeInsets.all(14),
                            child: Text(
                              'Good to know: you cannot burn fat from just one area. Belly fat '
                              'comes down with a steady calorie deficit, daily movement, good '
                              'sleep and a mix of strength and cardio. Ab exercises build the '
                              'muscle underneath, and a lower body fat level is what shows it.',
                              style: text.bodySmall!.copyWith(height: 1.45),
                            ),
                          ),
                        );
                      }
                      final e = results[i - (showNote ? 2 : 1)];
                      final best = player?.records[e.id];
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: SystemPanel(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => ExerciseDetailScreen(exerciseId: e.id),
                            ),
                          ),
                          child: Row(
                            children: [
                              ExerciseFigure(exercise: e, size: 64, playing: false),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(e.name, style: text.titleMedium),
                                    Text(
                                      '${e.muscles}. ${e.difficultyLabel}, '
                                      '${e.equipmentLabel.toLowerCase()}.',
                                      style: text.bodySmall!.copyWith(color: Hx.textDim),
                                    ),
                                  ],
                                ),
                              ),
                              if (best != null) ...[
                                const SizedBox(width: 8),
                                Tag(
                                  e.tracking == Tracking.reps ? 'Best $best' : 'Best ${best}s',
                                  color: Hx.gold,
                                ),
                              ],
                              const Icon(Icons.chevron_right, color: Hx.textDim),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
