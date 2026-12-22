import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/charts.dart';
import '../../core/motion.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../domain/engine.dart';
import '../../domain/exercise_catalog.dart';
import '../../domain/extras.dart';
import '../../domain/models.dart';
import '../../domain/tracking_models.dart';
import '../../state/app_controller.dart';

/// Calendar, lifts and body measurements in one place.
class HistoryScreen extends ConsumerWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('History'),
          bottom: const TabBar(
            labelColor: Hx.text,
            unselectedLabelColor: Hx.textDim,
            indicatorColor: Hx.mana,
            dividerColor: Colors.transparent,
            tabs: [Tab(text: 'Calendar'), Tab(text: 'Lifts'), Tab(text: 'Body')],
          ),
        ),
        body: const TabBarView(children: [_CalendarTab(), _LiftsTab(), _BodyTab()]),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Calendar
// ---------------------------------------------------------------------------

class _CalendarTab extends ConsumerWidget {
  const _CalendarTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(appProvider);
    final player = state.player!;
    final text = Theme.of(context).textTheme;
    final today = todayKey();
    final monday = Engine.weekKeyFor(today);

    final perDay = <String, int>{};
    var thisQ = 0, thisMin = 0, thisXp = 0, lastQ = 0, lastMin = 0, lastXp = 0;
    for (final q in [...state.today, ...state.history]) {
      if (q.status != QuestStatus.completed) continue;
      perDay[q.dateKey] = (perDay[q.dateKey] ?? 0) + 1;
      final g = dayGap(monday, q.dateKey);
      final mins = (q.minutes * q.progress).round();
      if (g >= 0 && g < 7) {
        thisQ++;
        thisMin += mins;
        thisXp += q.xpEarned;
      } else if (g >= -7 && g < 0) {
        lastQ++;
        lastMin += mins;
        lastXp += q.xpEarned;
      }
    }

    const weeks = 16;
    final start = parseDateKey(monday).subtract(const Duration(days: 7 * (weeks - 1)));

    Color shade(int n) {
      if (n <= 0) return Colors.white.withValues(alpha: 0.07);
      if (n == 1) return Hx.mana.withValues(alpha: 0.40);
      if (n == 2) return Hx.mana.withValues(alpha: 0.70);
      return Hx.mana;
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
      children: [
        FadeSlideIn(
          child: SystemPanel(
            padding: const EdgeInsets.all(14),
            child: LayoutBuilder(
              builder: (context, c) {
                const gap = 3.0;
                final cell = ((c.maxWidth - gap * (weeks - 1)) / weeks).clamp(6.0, 22.0);
                return Semantics(
                  label: 'Activity calendar for the last $weeks weeks',
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (var w = 0; w < weeks; w++)
                        Padding(
                          padding: EdgeInsets.only(right: w == weeks - 1 ? 0 : gap),
                          child: Column(
                            children: [
                              for (var d = 0; d < 7; d++)
                                Builder(builder: (context) {
                                  final date = start.add(Duration(days: w * 7 + d));
                                  final key = dateKey(date);
                                  final future = dayGap(today, key) > 0;
                                  return Container(
                                    width: cell,
                                    height: cell,
                                    margin: const EdgeInsets.only(bottom: gap),
                                    decoration: BoxDecoration(
                                      color: future ? Colors.transparent : shade(perDay[key] ?? 0),
                                      borderRadius: BorderRadius.circular(cell / 4),
                                      border: key == today
                                          ? Border.all(color: Hx.text, width: 1.2)
                                          : null,
                                    ),
                                  );
                                }),
                            ],
                          ),
                        ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
        const SectionHeading('This week and last'),
        Row(
          children: [
            Expanded(child: _WeekCard(title: 'This week', quests: thisQ, minutes: thisMin, xp: thisXp)),
            const SizedBox(width: 10),
            Expanded(child: _WeekCard(title: 'Last week', quests: lastQ, minutes: lastMin, xp: lastXp)),
          ],
        ),
        const SectionHeading('All time'),
        SystemPanel(
          child: Row(
            children: [
              _Stat(value: '${player.questsCompleted}', label: 'Quests'),
              _Stat(value: '${player.activeMinutes}', label: 'Active min'),
              _Stat(value: '${player.bestStreak}', label: 'Best streak'),
              _Stat(value: '${player.totalXp}', label: 'Total XP'),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Text(
          'Darker squares mean more quests that day. Today has an outline.',
          style: text.bodySmall!.copyWith(color: Hx.textDim),
        ),
      ],
    );
  }
}

class _WeekCard extends StatelessWidget {
  const _WeekCard({required this.title, required this.quests, required this.minutes, required this.xp});

  final String title;
  final int quests;
  final int minutes;
  final int xp;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return SystemPanel(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: text.labelMedium!.copyWith(color: Hx.textDim)),
          const SizedBox(height: 6),
          CountUp(value: quests, suffix: ' quests', style: text.titleLarge),
          Text('$minutes min  |  $xp XP', style: text.bodySmall!.copyWith(color: Hx.textDim)),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Expanded(
      child: Column(
        children: [
          Text(value, style: text.titleLarge),
          Text(label, style: text.bodySmall!.copyWith(color: Hx.textDim), textAlign: TextAlign.center),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Lifts
// ---------------------------------------------------------------------------

class _LiftsTab extends ConsumerWidget {
  const _LiftsTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(appProvider);
    final lbs = state.player!.useLbs;
    final text = Theme.of(context).textTheme;
    final bests = Extras.personalBests(state);

    if (bests.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Text(
            'No lifts logged yet. During a workout with weights (dumbbells, barbell, '
            'cables, machines or kettlebell) set the weight you used. Your records and '
            'progress will show up here.',
            textAlign: TextAlign.center,
            style: text.bodyMedium!.copyWith(color: Hx.textDim, height: 1.4),
          ),
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
      itemCount: bests.length,
      itemBuilder: (context, i) {
        final b = bests[i];
        final e = ExerciseCatalog.byId(b.exerciseId);
        return FadeSlideIn(
          delay: Duration(milliseconds: 40 * (i < 10 ? i : 10)),
          child: Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: SystemPanel(
              onTap: () => _showLift(context, state, e, lbs),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(e.name, style: text.titleMedium),
                        Text('${b.sets} sets logged',
                            style: text.bodySmall!.copyWith(color: Hx.textDim)),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text('${Extras.formatWeight(b.bestKg, lbs)} x ${b.bestReps}',
                          style: text.titleSmall!.copyWith(color: Hx.gold)),
                      Text('est. max ${Extras.formatWeight(b.e1rm, lbs)}',
                          style: text.bodySmall!.copyWith(color: Hx.textDim)),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _showLift(BuildContext context, AppState state, Exercise e, bool lbs) {
    final entries = state.lifts[e.id] ?? const <LiftEntry>[];
    final series = [for (final l in entries) Extras.toDisplay(l.e1rm, lbs)];
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        final text = Theme.of(context).textTheme;
        return SafeArea(
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(20, 6, 20, 20),
            children: [
              Text(e.name, style: text.headlineSmall),
              Text('Estimated max over time (${lbs ? 'lb' : 'kg'})',
                  style: text.bodySmall!.copyWith(color: Hx.textDim)),
              const SizedBox(height: 12),
              MiniLineChart(values: series, color: Hx.gold, semanticLabel: '${e.name} progress chart'),
              const SectionHeading('Recent sets'),
              for (final l in entries.reversed.take(12))
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Row(
                    children: [
                      Expanded(child: Text(l.date, style: text.bodySmall!.copyWith(color: Hx.textDim))),
                      Text('${Extras.formatWeight(l.kg, lbs)} x ${l.reps}', style: text.bodyMedium),
                    ],
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------
// Body
// ---------------------------------------------------------------------------

class _BodyTab extends ConsumerStatefulWidget {
  const _BodyTab();

  @override
  ConsumerState<_BodyTab> createState() => _BodyTabState();
}

class _BodyTabState extends ConsumerState<_BodyTab> {
  final _weight = TextEditingController();
  final _waist = TextEditingController();

  @override
  void dispose() {
    _weight.dispose();
    _waist.dispose();
    super.dispose();
  }

  double? _num(String v) => double.tryParse(v.trim().replaceAll(',', '.'));

  void _save() {
    final lbs = ref.read(appProvider).player!.useLbs;
    final w = _num(_weight.text);
    final waist = _num(_waist.text);
    if (w == null && waist == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter your weight or waist first.')),
      );
      return;
    }
    ref.read(appProvider.notifier).addMeasurement(
          Measurement(
            date: todayKey(),
            weightKg: w == null ? null : Extras.fromDisplay(w, lbs),
            waistCm: waist,
          ),
        );
    _weight.clear();
    _waist.clear();
    FocusScope.of(context).unfocus();
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Saved for today.')));
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appProvider);
    final lbs = state.player!.useLbs;
    final text = Theme.of(context).textTheme;
    final weights = [
      for (final m in state.measurements)
        if (m.weightKg != null) Extras.toDisplay(m.weightKg!, lbs),
    ];
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
      children: [
        SystemPanel(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Log today', style: text.titleMedium),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _weight,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: InputDecoration(labelText: 'Weight (${lbs ? 'lb' : 'kg'})'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: _waist,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(labelText: 'Waist (cm)'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton(onPressed: _save, child: const Text('Save')),
              ),
              const SizedBox(height: 6),
              Text(
                'Optional and private. It never leaves your phone.',
                style: text.bodySmall!.copyWith(color: Hx.textDim),
              ),
            ],
          ),
        ),
        const SectionHeading('Weight over time'),
        SystemPanel(
          padding: const EdgeInsets.all(14),
          child: weights.length < 2
              ? Text('Log at least two days to see a chart.',
                  style: text.bodySmall!.copyWith(color: Hx.textDim))
              : MiniLineChart(values: weights, color: Hx.vital, semanticLabel: 'Weight chart'),
        ),
        const SectionHeading('Entries'),
        if (state.measurements.isEmpty)
          Text('Nothing logged yet.', style: text.bodySmall!.copyWith(color: Hx.textDim)),
        for (final m in state.measurements.reversed.take(20))
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              children: [
                Expanded(child: Text(m.date, style: text.bodySmall!.copyWith(color: Hx.textDim))),
                Text(
                  [
                    if (m.weightKg != null) Extras.formatWeight(m.weightKg!, lbs),
                    if (m.waistCm != null) '${m.waistCm!.toStringAsFixed(1)} cm waist',
                  ].join('   '),
                  style: text.bodyMedium,
                ),
              ],
            ),
          ),
      ],
    );
  }
}
