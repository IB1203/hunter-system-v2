import 'dart:math';

import '../core/game_rules.dart';
import 'engine.dart';
import 'exercise_catalog.dart';
import 'models.dart';
import 'quest_generator.dart';
import 'tracking_models.dart';

// ---------------------------------------------------------------------------
// Skill tree
// ---------------------------------------------------------------------------

class Perk {
  const Perk(this.id, this.name, this.description, this.maxRank, this.icon);

  final String id;
  final String name;

  /// What one rank does.
  final String description;
  final int maxRank;
  final int icon;
}

/// Spend one skill point per rank. Players earn a point every level.
class Perks {
  const Perks._();

  static const List<Perk> all = [
    Perk('second_wind', 'Second Wind', '+3% XP from every quest.', 5, 0),
    Perk('treasure', 'Treasure Hunter', '+10% gold from quests.', 3, 1),
    Perk('guardian', 'Guardian', 'Hold 1 more Streak Shield.', 3, 2),
    Perk('iron_will', 'Iron Will', 'Missed-quest penalty is 5 XP smaller.', 3, 3),
    Perk('boss_hunter', 'Boss Hunter', '+10% damage to the weekly boss.', 5, 4),
    Perk('pathfinder', 'Pathfinder', 'Earn up to 2 more gold a day from steps.', 3, 5),
  ];

  static const int resetCost = 100;

  static Perk? byId(String id) {
    for (final p in all) {
      if (p.id == id) return p;
    }
    return null;
  }

  static int rank(Player p, String id) => p.perks[id] ?? 0;
  static int earned(Player p) => max(0, p.level - 1);
  static int spent(Player p) => p.perks.values.fold(0, (a, b) => a + b);
  static int free(Player p) => max(0, earned(p) - spent(p));

  static bool canUpgrade(Player p, String id) {
    final perk = byId(id);
    return perk != null && free(p) > 0 && rank(p, id) < perk.maxRank;
  }

  static bool upgrade(Player p, String id) {
    if (!canUpgrade(p, id)) return false;
    p.perks[id] = rank(p, id) + 1;
    return true;
  }

  /// Refunds every point for gold. Returns false if the player cannot pay.
  static bool reset(Player p) {
    if (p.perks.isEmpty || p.gold < resetCost) return false;
    p.gold -= resetCost;
    p.perks.clear();
    return true;
  }

  static double xpMultiplier(Player p) => 1 + 0.03 * rank(p, 'second_wind');
  static double goldMultiplier(Player p) => 1 + 0.10 * rank(p, 'treasure');
  static double bossDamageMultiplier(Player p) => 1 + 0.10 * rank(p, 'boss_hunter');
  static int shieldCap(Player p) => GameRules.maxShields + rank(p, 'guardian');
  static int penaltyXp(Player p, int base) => max(0, base - 5 * rank(p, 'iron_will'));
  static int stepGoldCap(Player p) =>
      GameRules.maxStepGoldPerDay + 2 * rank(p, 'pathfinder');
}

// ---------------------------------------------------------------------------
// Multi-week plans
// ---------------------------------------------------------------------------

class PlanDef {
  PlanDef({
    required this.id,
    required this.name,
    required this.summary,
    required this.sessions,
    required this.weeks,
    required this.build,
  });

  final String id;
  final String name;
  final String summary;
  final int sessions;
  final int weeks;

  /// The tasks for session [index] (0-based).
  final List<QuestTask> Function(int index) build;
}

class Plans {
  const Plans._();

  static QuestTask _task(String id, int sets, int target, int rest) => QuestTask(
        exerciseId: id,
        sets: sets,
        target: target,
        tracking: ExerciseCatalog.byId(id).tracking,
        restSeconds: rest,
      );

  /// Reps or seconds for an exercise, growing a little each session.
  static QuestTask _grow(String id, int i, {int sets = 2, int reps = 10, int secs = 25, int rest = 30}) {
    final timed = ExerciseCatalog.byId(id).tracking == Tracking.seconds;
    return _task(id, sets + (i >= 14 ? 1 : 0), timed ? secs + i : reps + i ~/ 3, rest);
  }

  static final List<PlanDef> all = [
    PlanDef(
      id: 'pushup20',
      name: 'Push-up 20',
      summary: 'Build from 5 to 20 push-ups in six weeks, three sessions a week.',
      sessions: 18,
      weeks: 6,
      build: (i) => [
        _task('push_up', 3, 5 + (i * 15 / 17).round(), 60),
        _task('plank', 2, 20 + i * 2, 45),
      ],
    ),
    PlanDef(
      id: 'plank2min',
      name: 'Plank to 2 minutes',
      summary: 'A daily plank that grows from 20 seconds to nearly two minutes.',
      sessions: 20,
      weeks: 4,
      build: (i) => [_task('plank', 3, 20 + i * 5, 45)],
    ),
    PlanDef(
      id: 'squat_builder',
      name: 'Squat builder',
      summary: 'Four weeks of squats, from 10 to 25 reps a set.',
      sessions: 20,
      weeks: 4,
      build: (i) => [
        _task('bodyweight_squat', 4, 10 + (i * 15 / 19).round(), 60),
        _task('glute_bridge', 2, 12 + (i ~/ 4) * 2, 45),
      ],
    ),
    PlanDef(
      id: 'walk_to_jog',
      name: 'Walk to jog',
      summary: 'Eight weeks of gentle run-and-walk intervals. Rest time is your walking.',
      sessions: 24,
      weeks: 8,
      build: (i) => [
        _task('march_in_place', 1, 60, 10),
        _task('jog_in_place', 4 + i ~/ 8, 30 + i * 5, 60),
      ],
    ),
    PlanDef(
      id: 'abs28',
      name: '28-day six-pack plan',
      summary: 'Four weeks of short ab sessions for the upper, lower and side abs. '
          'Pair it with cardio, protein and sleep: abs show when body fat is low.',
      sessions: 28,
      weeks: 4,
      build: (i) {
        const upper = ['crunch_reach_ceiling', 'long_arm_crunch', 'frog_crunch', 'pulse_crunch', 'heel_taps', 'butterfly_situp'];
        const lower = ['lying_knee_tuck', 'reverse_crunch', 'leg_drop', 'flutter_kick', 'lying_hip_raise', 'scissor_cross'];
        const waist = ['side_crunch', 'russian_twist', 'bicycle_crunch_slow', 'plank_hip_dips', 'standing_oblique_crunch', 'side_plank_hip_dip'];
        return [
          _grow(upper[i % upper.length], i),
          _grow(lower[(i + 1) % lower.length], i),
          _grow(waist[(i + 2) % waist.length], i),
          _grow('forearm_plank', i, secs: 20),
        ];
      },
    ),
    PlanDef(
      id: 'fatburn4',
      name: '4-week fat burn',
      summary: 'Three interval sessions a week that build from gentle to hard. '
          'No equipment. Walk on the other days for the best results.',
      sessions: 12,
      weeks: 4,
      build: (i) => [
        _task('march_in_place', 1, 60, 10),
        _task('tabata_jacks', 3 + i ~/ 4, 20 + i, 30),
        _task('tabata_mountain_climbers', 3 + i ~/ 4, 20 + i, 30),
        _task('squat_reach', 3 + i ~/ 4, 25 + i, 30),
        _task('shadow_boxing_hiit', 2 + i ~/ 4, 30 + i, 30),
      ],
    ),
    PlanDef(
      id: 'core30',
      name: '30-day core',
      summary: 'One short core session a day for a month.',
      sessions: 30,
      weeks: 5,
      build: (i) {
        const pool = ['plank', 'crunch', 'dead_bug', 'bicycle_crunch', 'flutter_kick', 'reverse_crunch'];
        final a = pool[i % pool.length];
        final b = pool[(i + 2) % pool.length];
        final c = pool[(i + 4) % pool.length];
        QuestTask t(String id) {
          final timed = ExerciseCatalog.byId(id).tracking == Tracking.seconds;
          return _task(id, 2 + i ~/ 15, timed ? 20 + i : 10 + i ~/ 2, 30);
        }

        return [t(a), t(b), t(c)];
      },
    ),
  ];

  static PlanDef? byId(String id) {
    for (final p in all) {
      if (p.id == id) return p;
    }
    return null;
  }
}

// ---------------------------------------------------------------------------
// Logging, routines, plans, water
// ---------------------------------------------------------------------------

class LiftResult {
  const LiftResult({required this.isPR, required this.e1rm});
  final bool isPR;
  final double e1rm;
}

class LiftBest {
  const LiftBest({
    required this.exerciseId,
    required this.bestKg,
    required this.bestReps,
    required this.e1rm,
    required this.sets,
    required this.lastDate,
  });

  final String exerciseId;
  final double bestKg;
  final int bestReps;
  final double e1rm;
  final int sets;
  final String lastDate;
}

class Extras {
  const Extras._();

  static const double kgPerLb = 0.45359237;
  static const Set<Equipment> weightedGear = {
    Equipment.barbell,
    Equipment.dumbbells,
    Equipment.kettlebell,
    Equipment.cables,
    Equipment.machines,
  };

  // ---- Units ---------------------------------------------------------------

  static double toDisplay(double kg, bool lbs) => lbs ? kg / kgPerLb : kg;
  static double fromDisplay(double value, bool lbs) => lbs ? value * kgPerLb : value;

  static String formatWeight(double kg, bool lbs) {
    final v = (toDisplay(kg, lbs) * 2).round() / 2;
    final text = v == v.roundToDouble() ? '${v.round()}' : v.toStringAsFixed(1);
    return '$text ${lbs ? 'lb' : 'kg'}';
  }

  // ---- Lift logging ----------------------------------------------------------

  static bool isWeighted(Exercise e) => e.equipment.any(weightedGear.contains);

  /// How much one tap of + changes the weight, in the player's display unit.
  static double stepFor(Exercise e, bool lbs) {
    if (e.equipment.contains(Equipment.machines)) return lbs ? 10 : 5;
    if (e.equipment.contains(Equipment.kettlebell)) return lbs ? 10 : 4;
    if (e.equipment.contains(Equipment.barbell) || e.equipment.contains(Equipment.cables)) {
      return lbs ? 5 : 2.5;
    }
    return lbs ? 5 : 2;
  }

  static LiftResult logLift(
    AppState s,
    String exerciseId,
    double kg,
    int reps,
    String date, {
    String? at,
  }) {
    final list = s.lifts.putIfAbsent(exerciseId, () => []);
    final previous = list.fold<double>(0, (m, l) => max(m, l.e1rm));
    final entry = LiftEntry(date: date, kg: kg, reps: reps);
    list.add(entry);
    if (list.length > 80) list.removeRange(0, list.length - 80);
    final isPR = previous > 0 && entry.e1rm > previous + 0.01;
    if (isPR) {
      Engine.pushAlert(
        s,
        AlertKind.reward,
        'New personal record',
        '${ExerciseCatalog.byId(exerciseId).name}: '
            '${formatWeight(kg, s.player?.useLbs ?? false)} x $reps.',
        at ?? DateTime.now().toIso8601String(),
      );
    }
    return LiftResult(isPR: isPR, e1rm: entry.e1rm);
  }

  /// The weight to try next, in kg, or null if there is no history. It goes
  /// up one step when every set at the heaviest weight last time hit the
  /// target reps, and stays the same otherwise.
  static double? suggestWeight(AppState s, String exerciseId, {required int targetReps}) {
    final list = s.lifts[exerciseId];
    if (list == null || list.isEmpty) return null;
    final lastDate = list.last.date;
    final session = list.where((l) => l.date == lastDate).toList();
    final top = session.map((l) => l.kg).reduce(max);
    final atTop = session.where((l) => l.kg == top);
    final hitAll = atTop.every((l) => l.reps >= targetReps);
    if (!hitAll) return top;
    final lbs = s.player?.useLbs ?? false;
    final exercise = ExerciseCatalog.byId(exerciseId);
    return top + fromDisplay(stepFor(exercise, lbs), lbs);
  }

  static List<LiftBest> personalBests(AppState s) {
    final out = <LiftBest>[];
    for (final e in s.lifts.entries) {
      if (e.value.isEmpty) continue;
      var best = e.value.first;
      for (final l in e.value) {
        if (l.e1rm > best.e1rm) best = l;
      }
      out.add(LiftBest(
        exerciseId: e.key,
        bestKg: best.kg,
        bestReps: best.reps,
        e1rm: best.e1rm,
        sets: e.value.length,
        lastDate: e.value.last.date,
      ));
    }
    out.sort((a, b) => b.lastDate.compareTo(a.lastDate));
    return out;
  }

  // ---- Body measurements -----------------------------------------------------

  static void addMeasurement(AppState s, Measurement m) {
    s.measurements.removeWhere((x) => x.date == m.date);
    s.measurements.add(m);
    s.measurements.sort((a, b) => a.date.compareTo(b.date));
    if (s.measurements.length > 400) {
      s.measurements.removeRange(0, s.measurements.length - 400);
    }
  }

  // ---- Water -------------------------------------------------------------------

  static const int waterGold = 10;

  static int waterToday(AppState s, String day) => s.waterKey == day ? s.waterMl : 0;

  /// Adds (or removes, if negative) water. Reaching the daily goal pays a
  /// little gold once a day. Returns the gold paid.
  static int addWater(AppState s, String day, int ml, {String? at}) {
    final p = s.player;
    if (p == null) return 0;
    if (s.waterKey != day) {
      s.waterKey = day;
      s.waterMl = 0;
    }
    s.waterMl = (s.waterMl + ml).clamp(0, 6000);
    if (s.waterMl >= p.waterGoalMl && p.waterGoldKey != day) {
      p.waterGoldKey = day;
      p.gold += waterGold;
      p.goldTotal += waterGold;
      Engine.pushAlert(
        s,
        AlertKind.reward,
        'Hydration goal reached',
        '+$waterGold gold for drinking ${p.waterGoalMl} ml today.',
        at ?? DateTime.now().toIso8601String(),
      );
      return waterGold;
    }
    return 0;
  }

  // ---- Custom routines -------------------------------------------------------

  static String newRoutineId() => 'r${DateTime.now().microsecondsSinceEpoch}';

  static void saveRoutine(AppState s, Routine r) {
    final i = s.routines.indexWhere((x) => x.id == r.id);
    if (i >= 0) {
      s.routines[i] = r;
    } else {
      s.routines.add(r);
    }
  }

  static void deleteRoutine(AppState s, String id) =>
      s.routines.removeWhere((r) => r.id == id);

  /// Why an extra workout (routine or plan session) cannot start now.
  static String? extraLockReason(AppState s) {
    final daily = s.dailyQuest;
    if (s.player == null || daily == null) return 'Not ready.';
    if (s.readiness?.pain ?? false) return 'Closed while you are resting.';
    if (daily.status == QuestStatus.pending) return 'Finish today\'s main quest first.';
    if (s.gatesToday >= GameRules.maxGatesPerDay) {
      return 'Daily limit of ${GameRules.maxGatesPerDay} extra workouts reached.';
    }
    if (s.today.any((q) => q.status == QuestStatus.pending)) {
      return 'Finish your current quest first.';
    }
    return null;
  }

  static int _minutes(List<QuestTask> tasks) {
    final seconds = tasks.fold<int>(0, (a, t) => a + t.estimatedSeconds);
    return max(1, (seconds / 60).round());
  }

  static int _reward(int minutes) =>
      max(5, (minutes * GameRules.xpPerTrainingMinute * GameRules.gateXpMultiplier / 5).round() * 5);

  static Quest? enterRoutine(AppState s, String today, String routineId) {
    final p = s.player;
    final routine = s.routines.where((r) => r.id == routineId).firstOrNull;
    if (p == null || routine == null || routine.items.isEmpty) return null;
    if (extraLockReason(s) != null) return null;
    final tasks = <QuestTask>[];
    for (final item in routine.items) {
      final e = ExerciseCatalog.byId(item.exerciseId);
      final t = QuestGenerator.taskFor(p, e, sets: item.sets);
      t.target = item.target;
      tasks.add(t);
    }
    final minutes = _minutes(tasks);
    final quest = Quest(
      id: '$today-routine-$routineId-${s.today.length}',
      dateKey: today,
      kind: QuestKind.gate,
      focus: QuestFocus.fullBody,
      title: routine.name,
      minutes: minutes,
      tasks: tasks,
      xpReward: _reward(minutes),
      reason: 'Your own routine. The sets and reps are the ones you chose.',
    );
    s.today.add(quest);
    Engine.adaptQuestToEquipment(s, quest);
    return quest;
  }

  // ---- Plans -------------------------------------------------------------------

  static bool startPlan(AppState s, String id) {
    final p = s.player;
    if (p == null || Plans.byId(id) == null) return false;
    p.activePlanId = id;
    p.planDone = 0;
    return true;
  }

  static void stopPlan(AppState s) {
    final p = s.player;
    if (p == null) return;
    p.activePlanId = '';
    p.planDone = 0;
  }

  static PlanDef? activePlan(AppState s) {
    final id = s.player?.activePlanId ?? '';
    return id.isEmpty ? null : Plans.byId(id);
  }

  static String? planLockReason(AppState s) {
    if (activePlan(s) == null) return 'Pick a plan first.';
    return extraLockReason(s);
  }

  static Quest? enterPlanSession(AppState s, String today) {
    final plan = activePlan(s);
    final p = s.player;
    if (plan == null || p == null || planLockReason(s) != null) return null;
    final index = p.planDone.clamp(0, plan.sessions - 1);
    final tasks = plan.build(index);
    final minutes = _minutes(tasks);
    final quest = Quest(
      id: '$today-plan-${plan.id}-$index',
      dateKey: today,
      kind: QuestKind.gate,
      focus: QuestFocus.fullBody,
      title: '${plan.name}: session ${index + 1} of ${plan.sessions}',
      minutes: minutes,
      tasks: tasks,
      xpReward: _reward(minutes),
      planId: plan.id,
      reason: 'Part of your ${plan.weeks}-week plan. Finish every set to move on.',
    );
    s.today.add(quest);
    Engine.adaptQuestToEquipment(s, quest);
    return quest;
  }

  /// Called when any quest finishes: moves a plan forward and celebrates the
  /// last session.
  static void onQuestFinished(AppState s, Quest q, String at) {
    final p = s.player;
    if (p == null || q.planId == null || q.planId != p.activePlanId) return;
    if (q.progress < 0.999) return;
    final plan = Plans.byId(q.planId!);
    if (plan == null) return;
    p.planDone++;
    if (p.planDone >= plan.sessions) {
      p.gold += 50;
      p.goldTotal += 50;
      p.activePlanId = '';
      p.planDone = 0;
      Engine.pushAlert(s, AlertKind.reward, 'Plan complete: ${plan.name}',
          'Every session done. +50 gold. Pick your next plan.', at);
    }
  }
}
