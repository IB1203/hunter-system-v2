import 'dart:math';

import '../core/game_rules.dart';
import 'exercise_catalog.dart';
import 'extras.dart';
import 'models.dart';
import 'programs.dart';
import 'quest_generator.dart';

/// Decides *how activity is rewarded*: XP, levels, ranks, streaks and
/// achievements. Pure Dart with no Flutter imports, so every rule here can be
/// unit-tested without a device.
class Engine {
  const Engine._();

  // -------------------------------------------------------------------------
  // Lifecycle
  // -------------------------------------------------------------------------

  static void startNewPlayer(AppState s, Player player, String today) {
    player.createdKey = today;
    s.player = player;
    s.today = [];
    s.history = [];
    s.xpLog = [];
    s.readiness = null;
    s.alerts = [];
    s.boss = null;
    s.emergencyKey = null;
    s.nextAlertId = 1;
    s.today.add(QuestGenerator.generate(player: player, date: today));
    _ensureBoss(s, today, '${today}T00:00:00');
    pushAlert(
      s,
      AlertKind.info,
      'Player awakened',
      'Welcome, ${player.name}. Your first quest is waiting. Finish it to begin.',
      '${today}T00:00:00',
    );
  }

  // -------------------------------------------------------------------------
  // The System inbox
  // -------------------------------------------------------------------------

  static SystemAlert pushAlert(
    AppState s,
    AlertKind kind,
    String title,
    String body,
    String at, {
    bool banner = false,
  }) {
    final alert = SystemAlert(
      id: s.nextAlertId++,
      at: at,
      kind: kind,
      title: title,
      body: body,
      banner: banner,
    );
    s.alerts.insert(0, alert);
    if (s.alerts.length > 60) s.alerts.removeRange(60, s.alerts.length);
    return alert;
  }

  static void markAllRead(AppState s) {
    for (final a in s.alerts) {
      a.read = true;
    }
  }

  /// Call when the app opens or returns to the foreground. Archives
  /// yesterday's quests, settles penalties and prepares today's. Returns true
  /// if anything changed.
  static bool rollover(AppState s, String today, {DateTime? now}) {
    final player = s.player;
    if (player == null) return false;
    var changed = false;
    final at = (now ?? parseDateKey(today)).toIso8601String();

    if (s.readiness != null && s.readiness!.dateKey != today) {
      s.readiness = null;
      changed = true;
    }

    final stale = s.today.where((q) => q.dateKey != today).toList();
    if (stale.isNotEmpty) {
      for (final q in stale) {
        if (q.status == QuestStatus.pending) {
          // Work that was done still counts; untouched quests are just missed.
          finishQuest(s, q, at: '${q.dateKey}T23:59:00');
        }
      }
      for (final q in stale) {
        if (q.status == QuestStatus.missed) _penalize(s, q, at);
      }
      s.today.removeWhere((q) => q.dateKey != today);
      s.history.insertAll(0, stale.reversed);
      if (s.history.length > 120) s.history.removeRange(120, s.history.length);
      changed = true;
    }

    final gap = dayGap(player.lastActiveKey, today);
    if (gap > GameRules.streakGraceGapDays && player.streak != 0) {
      player.streak = 0; // XP and level are never taken away by a streak reset.
      changed = true;
    }

    if (_ensureBoss(s, today, at)) changed = true;

    if (s.dailyQuest == null) {
      final returning = player.questsCompleted > 0 && gap >= 2;
      final quest = QuestGenerator.generate(
        player: player,
        date: today,
        kind: returning ? QuestKind.comeback : QuestKind.daily,
        readiness: s.readiness,
        recent: s.history,
      );
      s.today.insert(0, quest);
      pushAlert(
        s,
        AlertKind.quest,
        returning ? 'Welcome back, hunter' : 'A daily quest has arrived',
        '${quest.title}: ${quest.minutes} min for +${quest.xpReward} XP.',
        at,
      );
      changed = true;
    }

    if (_ensurePenaltyQuest(s, today, at)) changed = true;
    return changed;
  }

  // -------------------------------------------------------------------------
  // Penalties
  // -------------------------------------------------------------------------

  /// Applies the cost of a quest that ended with no work done. Safe to call
  /// twice for the same quest. Never lowers the level, and never applies on
  /// recovery days, in the opening days, or to bonus quests and gates.
  static void _penalize(AppState s, Quest q, String at) {
    final p = s.player;
    if (p == null || q.penalized) return;
    q.penalized = true;

    switch (q.kind) {
      case QuestKind.bonus:
      case QuestKind.gate:
        return;
      case QuestKind.penalty:
        if (p.cursed) {
          pushAlert(
            s,
            AlertKind.penalty,
            'Penalty quest abandoned',
            'The curse stays: your XP is cut by '
                '${((1 - GameRules.curseXpMultiplier) * 100).round()}% until you clear one.',
            at,
          );
        }
        return;
      case QuestKind.emergency:
        _takeHit(s, Perks.penaltyXp(s.player!, GameRules.missedEmergencyXpPenalty), curse: false,
            title: 'Emergency quest failed', at: at);
        return;
      case QuestKind.daily:
      case QuestKind.comeback:
        if (q.isRecovery) return;
        if (dayGap(p.createdKey, q.dateKey) < GameRules.penaltyGraceDays) return;
        _takeHit(s, Perks.penaltyXp(s.player!, GameRules.missedQuestXpPenalty), curse: true,
            title: 'Quest missed', at: at);
        return;
    }
  }

  static void _takeHit(
    AppState s,
    int xpLoss, {
    required bool curse,
    required String title,
    required String at,
  }) {
    final p = s.player!;
    if (p.shields > 0) {
      p.shields--;
      pushAlert(
        s,
        AlertKind.info,
        'Streak Shield used',
        '$title, but your shield absorbed the penalty. '
            '${p.shields} ${p.shields == 1 ? 'shield' : 'shields'} left.',
        at,
        banner: true,
      );
      return;
    }
    final loss = min(p.xp, xpLoss); // never drops a level
    p.xp -= loss;
    p.totalXp = max(0, p.totalXp - loss);
    p.penaltiesTaken++;
    if (curse) p.cursed = true;
    if (loss > 0) s.xpLog.insert(0, XpEvent(at, -loss, title));
    pushAlert(
      s,
      AlertKind.penalty,
      title,
      curse
          ? 'You lost $loss XP and the System has cursed you: XP is reduced until '
              'you clear a Penalty Quest. Your level is safe.'
          : 'You lost $loss XP. Your level is safe.',
      at,
      banner: true,
    );
  }

  static bool _ensurePenaltyQuest(AppState s, String today, String at) {
    final p = s.player;
    if (p == null || !p.cursed) return false;
    if (s.readiness?.pain ?? false) return false;
    if (p.restDayKey == today) return false;
    if (s.today.any((q) => q.kind == QuestKind.penalty)) return false;
    final quest = QuestGenerator.penaltyQuest(player: p, date: today);
    s.today.add(quest);
    pushAlert(
      s,
      AlertKind.penalty,
      'Penalty quest issued',
      'Clear it today (about ${quest.minutes} min) to lift the curse.',
      at,
      banner: true,
    );
    return true;
  }

  // -------------------------------------------------------------------------
  // Clock-driven events: emergencies, expiry, boss
  // -------------------------------------------------------------------------

  /// Runs everything that depends on the time of day. Call on launch, on
  /// resume and about once a minute while the app is open.
  static bool tick(AppState s, DateTime now) {
    if (s.player == null) return false;
    final today = dateKey(now);
    var changed = rollover(s, today, now: now);
    if (_expireTimed(s, now)) changed = true;
    if (_spawnEmergency(s, today, now)) changed = true;
    return changed;
  }

  /// When today's emergency opens, or null if there is none. Planned from
  /// the date alone, so the notification planner can announce it in advance.
  static EmergencyPlan? emergencyPlan(Player p, String day) {
    if (dayGap(p.createdKey, day) < GameRules.emergencyGraceDays) return null;
    final rng = Random(stableHash('$day|${p.createdKey}|emergency'));
    if (rng.nextInt(100) >= GameRules.emergencyChancePercent) return null;
    final span = GameRules.emergencyLatestHour - GameRules.emergencyEarliestHour + 1;
    final hour = GameRules.emergencyEarliestHour + rng.nextInt(span);
    final minute = rng.nextInt(4) * 15;
    return EmergencyPlan(hour, minute);
  }

  static bool _spawnEmergency(AppState s, String today, DateTime now) {
    final p = s.player!;
    if (s.emergencyKey == today) return false;
    final plan = emergencyPlan(p, today);
    if (plan == null) {
      s.emergencyKey = today;
      return true;
    }
    final opens = DateTime(now.year, now.month, now.day, plan.hour, plan.minute);
    if (now.isBefore(opens)) return false;
    s.emergencyKey = today;
    final deadline = opens.add(const Duration(minutes: GameRules.emergencyWindowMinutes));
    final daily = s.dailyQuest;
    final blocked = (s.readiness?.pain ?? false) ||
        p.restDayKey == today ||
        daily == null ||
        (daily.isRecovery) ||
        now.isAfter(deadline);
    if (blocked) return true;
    final quest = QuestGenerator.emergencyQuest(player: p, date: today);
    quest.deadline = deadline.toIso8601String();
    s.today.add(quest);
    pushAlert(
      s,
      AlertKind.danger,
      'EMERGENCY QUEST: ${quest.title}',
      'You have ${GameRules.emergencyWindowMinutes ~/ 60} hours. '
          '+${quest.xpReward} XP and ${quest.goldReward} bonus gold. '
          'Ignoring it costs ${GameRules.missedEmergencyXpPenalty} XP.',
      now.toIso8601String(),
      banner: true,
    );
    return true;
  }

  static bool _expireTimed(AppState s, DateTime now) {
    var changed = false;
    for (final q in List<Quest>.of(s.today)) {
      final deadline = q.deadlineAt;
      if (deadline == null || q.status != QuestStatus.pending) continue;
      if (!now.isAfter(deadline)) continue;
      finishQuest(s, q, at: deadline.toIso8601String());
      if (q.status == QuestStatus.missed) _penalize(s, q, now.toIso8601String());
      changed = true;
    }
    return changed;
  }

  // -------------------------------------------------------------------------
  // Weekly boss
  // -------------------------------------------------------------------------

  static const List<String> bossNames = [
    'The Iron Warden',
    'Hollow Titan',
    'Ashen Colossus',
    'Gloom Serpent',
    'Stormbound Sentinel',
    'The Pale Archer',
    'Crimson Behemoth',
    'Frost Revenant',
    'The Bone Cartographer',
    'Ember Matriarch',
    'Tidecaller Maw',
    'Obsidian Judge',
    'The Hollow Choir',
    'Gale-Scarred Roc',
    'Mirror Wraith',
    'Ironbark Elder',
  ];

  static String weekKeyFor(String today) {
    final d = parseDateKey(today);
    return dateKey(d.subtract(Duration(days: d.weekday - 1)));
  }

  static int bossHpFor(Player p) => min(
        GameRules.bossMaxHp,
        GameRules.bossBaseHp + GameRules.bossHpPerLevel * p.level,
      );

  static bool _ensureBoss(AppState s, String today, String at) {
    final p = s.player;
    if (p == null) return false;
    final week = weekKeyFor(today);
    final current = s.boss;
    if (current != null && current.weekKey == week) return false;
    if (current != null && !current.defeated) {
      pushAlert(
        s,
        AlertKind.boss,
        '${current.name} escaped',
        'You left it with ${current.hp} HP. A new boss has arrived.',
        at,
      );
    }
    final name = bossNames[stableHash(week) % bossNames.length];
    final hp = bossHpFor(p);
    s.boss = BossRaid(weekKey: week, name: name, maxHp: hp, hp: hp);
    pushAlert(
      s,
      AlertKind.boss,
      'Boss raid: $name',
      'Every quest you finish this week deals its XP as damage. '
          'Defeat it before Sunday ends for ${GameRules.bossRewardXp} XP, '
          '${GameRules.bossRewardGold} gold and a Streak Shield.',
      at,
    );
    return true;
  }

  /// True when the player missed exactly one day and can still save the streak.
  static bool streakAtRisk(AppState s, String today) {
    final p = s.player;
    if (p == null || p.streak == 0) return false;
    return dayGap(p.lastActiveKey, today) == GameRules.streakGraceGapDays;
  }

  // -------------------------------------------------------------------------
  // Readiness and quest changes
  // -------------------------------------------------------------------------

  static void submitReadiness(AppState s, Readiness r) {
    final player = s.player;
    if (player == null) return;
    s.readiness = r;

    // Reporting pain or illness protects the streak for the day.
    if (r.pain &&
        dayGap(player.lastActiveKey, r.dateKey) <= GameRules.streakGraceGapDays) {
      player.lastActiveKey = r.dateKey;
    }
    if (r.pain) {
      // Resting comes first: nothing timed or punishing while hurt or ill.
      s.today.removeWhere((q) =>
          q.status == QuestStatus.pending &&
          !q.started &&
          (q.kind == QuestKind.penalty || q.kind == QuestKind.emergency));
    }
    regenerateDaily(s, r.dateKey);
  }

  /// Rebuilds today's main quest. Does nothing once it has been started.
  static bool regenerateDaily(AppState s, String today, {int? minutes, QuestFocus? focus}) {
    final player = s.player;
    final current = s.dailyQuest;
    if (player == null) return false;
    if (current != null && (current.started || current.status != QuestStatus.pending)) {
      return false;
    }
    final quest = QuestGenerator.generate(
      player: player,
      date: today,
      kind: current?.kind ?? QuestKind.daily,
      readiness: s.readiness,
      recent: s.history,
      minutes: minutes,
      focus: focus,
      salt: s.today.length + (minutes ?? 0) + (focus?.index ?? 0) * 100,
    );
    if (current != null) s.today.remove(current);
    s.today.insert(0, quest);
    return true;
  }

  static bool canAddBonusQuest(AppState s) {
    final daily = s.dailyQuest;
    return s.player != null &&
        daily != null &&
        daily.status != QuestStatus.pending &&
        !(s.readiness?.pain ?? false) &&
        s.bonusQuestsToday < GameRules.maxBonusQuestsPerDay &&
        s.today.every((q) => q.status != QuestStatus.pending);
  }

  static Quest? addBonusQuest(AppState s, String today, {required int minutes, QuestFocus? focus}) {
    if (!canAddBonusQuest(s)) return null;
    final quest = QuestGenerator.generate(
      player: s.player!,
      date: today,
      kind: QuestKind.bonus,
      readiness: s.readiness,
      recent: s.history,
      minutes: minutes,
      focus: focus,
      salt: 50 + s.today.length,
    );
    s.today.add(quest);
    return quest;
  }

  /// Why a gate cannot be entered right now, or null if it can.
  static String? gateLockReason(AppState s, Program program) {
    final p = s.player;
    final daily = s.dailyQuest;
    if (p == null || daily == null) return 'Not ready.';
    if (p.level < program.minLevel) return 'Unlocks at level ${program.minLevel}.';
    if (s.readiness?.pain ?? false) return 'Closed while you are resting.';
    if (daily.status == QuestStatus.pending) return 'Finish today\'s main quest first.';
    if (daily.isRecovery && program.focus != QuestFocus.recovery &&
        program.focus != QuestFocus.mobility) {
      return 'Today is a recovery day. Gentle gates only.';
    }
    if (s.gatesToday >= GameRules.maxGatesPerDay) {
      return 'Daily limit of ${GameRules.maxGatesPerDay} gates reached.';
    }
    if (s.today.any((q) => q.status == QuestStatus.pending)) {
      return 'Finish your current quest first.';
    }
    if (!p.equipment.containsAll(program.needs)) {
      return 'Needs ${program.needs.map((e) => e.label.toLowerCase()).join(' and ')}.';
    }
    return null;
  }

  static Quest? enterGate(AppState s, String today, String programId) {
    final program = Programs.byId(programId);
    if (program == null || gateLockReason(s, program) != null) return null;
    final quest = QuestGenerator.fromProgram(
      player: s.player!,
      program: program,
      date: today,
      salt: s.today.length,
    );
    if (quest.tasks.isEmpty) return null;
    s.today.add(quest);
    return quest;
  }

  // -------------------------------------------------------------------------
  // Equipment changes
  // -------------------------------------------------------------------------

  /// The gear a quest's exercises need.
  static Set<Equipment> equipmentUsedBy(Quest q) => {
        for (final t in q.tasks) ...ExerciseCatalog.byId(t.exerciseId).equipment,
      };

  /// Which exercises in a quest need gear the player does not have.
  static List<Exercise> unusableExercises(Player p, Quest q) => [
        for (final t in q.tasks)
          if (!ExerciseCatalog.byId(t.exerciseId).equipment.every(p.equipment.contains))
            ExerciseCatalog.byId(t.exerciseId),
      ];

  /// Swaps untouched tasks that need gear the player no longer has for the
  /// closest exercise they can do. Returns how many were swapped.
  static int adaptQuestToEquipment(AppState s, Quest quest) {
    final p = s.player;
    if (p == null || quest.status != QuestStatus.pending) return 0;
    var swapped = 0;
    for (var i = 0; i < quest.tasks.length; i++) {
      final task = quest.tasks[i];
      if (task.setsDone > 0) continue;
      final exercise = ExerciseCatalog.byId(task.exerciseId);
      if (exercise.equipment.every(p.equipment.contains)) continue;
      final options = QuestGenerator.alternatives(
        p,
        exercise,
        exclude: {for (final t in quest.tasks) t.exerciseId},
      );
      if (options.isEmpty) continue;
      final replacement = QuestGenerator.taskFor(
        p,
        options.first,
        sets: task.sets,
        easy: quest.isRecovery,
      );
      replacement.swappedFrom = task.swappedFrom ?? task.exerciseId;
      quest.tasks[i] = replacement;
      swapped++;
    }
    return swapped;
  }

  /// Saves the player's equipment and brings today's quests in line with it.
  /// Buying gear rebuilds an untouched daily quest so it can use the new
  /// exercises; taking gear away swaps the exercises that need it. Quests
  /// already started are left alone, except for tasks not yet begun.
  static EquipmentChange setEquipment(AppState s, Set<Equipment> equipment, String today) {
    final p = s.player;
    if (p == null) return const EquipmentChange();
    final added = equipment.difference(p.equipment);
    final removed = p.equipment.difference(equipment);
    if (added.isEmpty && removed.isEmpty) return const EquipmentChange();
    p.equipment = {...equipment};
    final rebuilt = regenerateDaily(s, today);
    var swapped = 0;
    for (final q in s.today) {
      swapped += adaptQuestToEquipment(s, q);
    }
    return EquipmentChange(
      added: added,
      removed: removed,
      questRebuilt: rebuilt,
      tasksSwapped: swapped,
    );
  }

  // -------------------------------------------------------------------------
  // Planned rest day
  // -------------------------------------------------------------------------

  /// A rest day can be taken once a week, before today's quest is started.
  static bool canTakeRestDay(AppState s, String today) {
    final p = s.player;
    final q = s.dailyQuest;
    if (p == null || q == null) return false;
    if (q.dateKey != today || q.status != QuestStatus.pending || q.started) return false;
    return p.restWeekKey != weekKeyFor(today);
  }

  /// Skips today's quest on purpose. The streak is kept (but not extended),
  /// no penalty applies, and no emergency quest or penalty quest is issued.
  static bool takeRestDay(AppState s, String today, {String? at}) {
    if (!canTakeRestDay(s, today)) return false;
    final p = s.player!;
    final q = s.dailyQuest!;
    q.status = QuestStatus.missed;
    q.penalized = true;
    p.restWeekKey = weekKeyFor(today);
    p.restDayKey = today;
    p.lastActiveKey = today;
    s.today.removeWhere((x) =>
        x.status == QuestStatus.pending &&
        !x.started &&
        (x.kind == QuestKind.emergency || x.kind == QuestKind.penalty));
    pushAlert(
      s,
      AlertKind.info,
      'Rest day taken',
      'Your streak is protected. Recover well and come back tomorrow.',
      at ?? DateTime.now().toIso8601String(),
    );
    return true;
  }

  // -------------------------------------------------------------------------
  // Health sync
  // -------------------------------------------------------------------------

  /// Pays gold for today's steps: 1 per 1,000, up to 10 a day. Safe to call
  /// repeatedly as the step count grows; each gold is only ever paid once,
  /// and a lower reading (a re-sync, a device swap) never takes anything back.
  /// Returns the gold paid by this call.
  static int claimStepGold(AppState s, String day, int steps, {String? at}) {
    final p = s.player;
    if (p == null || steps <= 0) return 0;
    if (p.stepGoldKey != day) {
      p.stepGoldKey = day;
      p.stepGoldClaimed = 0;
    }
    final earned = min(Perks.stepGoldCap(p), steps ~/ GameRules.stepsPerGold);
    final pay = earned - p.stepGoldClaimed;
    if (pay <= 0) return 0;
    p.stepGoldClaimed = earned;
    p.gold += pay;
    p.goldTotal += pay;
    pushAlert(
      s,
      AlertKind.reward,
      '+$pay gold for walking',
      '$steps steps today. Steps pay ${GameRules.stepsPerGold} per gold, '
          'up to ${Perks.stepGoldCap(p)} a day.',
      at ?? DateTime.now().toIso8601String(),
    );
    return pay;
  }

  /// What to record a finished quest as in the phone's health data.
  static HealthWorkoutKind workoutKindFor(Quest q) {
    switch (q.focus) {
      case QuestFocus.cardio:
        return HealthWorkoutKind.interval;
      case QuestFocus.mobility:
      case QuestFocus.recovery:
        return HealthWorkoutKind.mindBody;
      case QuestFocus.upper:
      case QuestFocus.lower:
      case QuestFocus.fullBody:
        return HealthWorkoutKind.strength;
    }
  }

  /// Minutes of work to record: the planned time scaled by how much was done.
  static int workoutMinutes(Quest q) => max(1, (q.minutes * q.progress).round());

  // -------------------------------------------------------------------------
  // Shop
  // -------------------------------------------------------------------------

  static const List<ShopItem> shop = [
    ShopItem(
      id: 'shield',
      name: 'Streak Shield',
      description: 'Absorbs one missed-quest penalty automatically. '
          'Also earned every ${GameRules.streakShieldEvery} streak days and from bosses.',
      price: GameRules.shieldPrice,
    ),
    ShopItem(
      id: 'boost',
      name: 'XP Boost',
      description: '+50% XP on your next paying quest. Used automatically.',
      price: GameRules.boostPrice,
    ),
  ];

  static String? shopBlockReason(Player p, ShopItem item) {
    if (p.gold < item.price) return 'Not enough gold.';
    if (item.id == 'shield' && p.shields >= Perks.shieldCap(p)) {
      return 'You can hold ${Perks.shieldCap(p)} shields.';
    }
    if (item.id == 'boost' && p.boosts >= GameRules.maxBoosts) {
      return 'You can hold ${GameRules.maxBoosts} boosts.';
    }
    return null;
  }

  static bool buy(AppState s, String itemId) {
    final p = s.player;
    if (p == null) return false;
    final item = shop.where((i) => i.id == itemId).firstOrNull;
    if (item == null || shopBlockReason(p, item) != null) return false;
    p.gold -= item.price;
    if (item.id == 'shield') p.shields++;
    if (item.id == 'boost') p.boosts++;
    return true;
  }

  // -------------------------------------------------------------------------
  // During a workout
  // -------------------------------------------------------------------------

  /// Records one finished set. [amount] is the reps or seconds actually done.
  /// Returns true when it beats the player's previous best for that exercise.
  static bool logSet(AppState s, Quest quest, int taskIndex, int amount) {
    final player = s.player;
    if (player == null || quest.status != QuestStatus.pending) return false;
    final task = quest.tasks[taskIndex];
    if (task.finished) return false;
    task.setsDone++;

    final exercise = ExerciseCatalog.byId(task.exerciseId);
    player.attributes[exercise.attribute] =
        (player.attributes[exercise.attribute] ?? 0) + 1;
    if (quest.isRecovery) {
      player.attributes[Attribute.recovery] =
          (player.attributes[Attribute.recovery] ?? 0) + 1;
    }

    final previous = player.records[exercise.id];
    if (previous == null || amount > previous) {
      player.records[exercise.id] = amount;
      // A first-ever entry sets the baseline; it is not a "new best".
      if (previous != null && exercise.category != ExerciseCategory.mobility) {
        if (!quest.personalBests.contains(exercise.id)) {
          quest.personalBests.add(exercise.id);
        }
        return true;
      }
    }
    return false;
  }

  static void skipTask(Quest quest, int taskIndex) {
    if (quest.status != QuestStatus.pending) return;
    quest.tasks[taskIndex].skipped = true;
  }

  /// Replaces an exercise. A valid swap never fails the quest: the task keeps
  /// its full XP value.
  static void swapTask(AppState s, Quest quest, int taskIndex, String newExerciseId) {
    final player = s.player;
    if (player == null || quest.status != QuestStatus.pending) return;
    final old = quest.tasks[taskIndex];
    if (old.setsDone > 0) return;
    final replacement = QuestGenerator.taskFor(
      player,
      ExerciseCatalog.byId(newExerciseId),
      sets: old.sets,
      easy: quest.isRecovery,
    );
    replacement.swappedFrom = old.swappedFrom ?? old.exerciseId;
    quest.tasks[taskIndex] = replacement;
    player.swapsUsed++;
  }

  // -------------------------------------------------------------------------
  // Completion and rewards
  // -------------------------------------------------------------------------

  /// Closes a quest and pays out. Safe to call twice: the second call returns
  /// null and awards nothing.
  static QuestResult? finishQuest(AppState s, Quest quest, {required String at}) {
    final player = s.player;
    if (player == null || quest.status != QuestStatus.pending) return null;

    if (quest.doneSets == 0) {
      quest.status = QuestStatus.missed;
      return null;
    }

    quest.status = QuestStatus.completed;
    final day = quest.dateKey;
    final oldRank = player.rank;
    final oldLevel = player.level;
    var shieldEarned = false;

    // Streak.
    if (player.streakCountedKey != day) {
      final gap = dayGap(player.lastActiveKey, day);
      player.streak = gap <= GameRules.streakGraceGapDays ? player.streak + 1 : 1;
      player.streakCountedKey = day;
      if (player.streak > player.bestStreak) player.bestStreak = player.streak;
      if (player.streak % GameRules.streakShieldEvery == 0 &&
          player.shields < Perks.shieldCap(player)) {
        player.shields++;
        shieldEarned = true;
      }
    }
    player.lastActiveKey = day;

    // Counters.
    if (quest.kind != QuestKind.penalty) player.questsCompleted++;
    if (quest.isRecovery) player.recoveryQuests++;
    if (quest.kind == QuestKind.comeback) player.comebacks++;
    if (quest.kind == QuestKind.emergency && quest.progress >= 0.999) {
      player.emergenciesDone++;
    }
    if (quest.kind == QuestKind.gate) player.gatesDone++;
    player.activeMinutes += (quest.minutes * quest.progress).round();

    // XP is proportional to the work actually done.
    final base = (quest.xpReward * quest.progress).round();
    final bonus =
        (base * (GameRules.streakMultiplier(player.streak) - 1)).round();
    var boostBonus = 0;
    var boostUsed = false;
    if (base > 0 && player.boosts > 0) {
      player.boosts--;
      boostUsed = true;
      boostBonus = (base * (GameRules.boostMultiplier - 1)).round();
    }
    var curseCut = 0;
    if (base > 0 && player.cursed && quest.kind != QuestKind.penalty) {
      curseCut = ((base + bonus + boostBonus) * (1 - GameRules.curseXpMultiplier)).round();
    }
    // Second Wind: a skill-tree bonus on top of everything earned.
    final perkXp = ((base + bonus + boostBonus) * (Perks.xpMultiplier(player) - 1)).round();
    quest.xpEarned = base + bonus + boostBonus + perkXp - curseCut;
    _addXp(s, quest.xpEarned, quest.title, at);

    // Gold.
    var gold = ((quest.xpEarned ~/ GameRules.goldPerXpDivisor) * Perks.goldMultiplier(player)).round();
    if (quest.xpEarned > 0 && gold < 1) gold = 1;
    if (quest.progress >= 0.999) gold += quest.goldReward;
    quest.goldEarned = gold;
    player.gold += gold;
    player.goldTotal += gold;

    // A cleared penalty quest lifts the curse.
    var penaltyCleared = false;
    if (quest.kind == QuestKind.penalty && quest.progress >= 0.999 && player.cursed) {
      player.cursed = false;
      player.penaltiesCleared++;
      penaltyCleared = true;
      pushAlert(s, AlertKind.reward, 'Curse lifted',
          'Penalty cleared. Your XP is back to normal.', at);
    }

    // Boss damage.
    var bossDamage = 0;
    var bossDefeated = false;
    final boss = s.boss;
    if (boss != null && !boss.defeated && quest.xpEarned > 0) {
      bossDamage = min(boss.hp, (quest.xpEarned * Perks.bossDamageMultiplier(player)).round());
      boss.hp -= bossDamage;
      if (boss.hp <= 0) {
        boss.hp = 0;
        boss.defeated = true;
        bossDefeated = true;
        player.bossesDefeated++;
        player.gold += GameRules.bossRewardGold;
        player.goldTotal += GameRules.bossRewardGold;
        if (player.shields < Perks.shieldCap(player)) player.shields++;
        _addXp(s, GameRules.bossRewardXp, 'Boss defeated: ${boss.name}', at);
        pushAlert(s, AlertKind.boss, '${boss.name} defeated',
            '+${GameRules.bossRewardXp} XP, +${GameRules.bossRewardGold} gold and a Streak Shield.', at);
      }
    }

    if (player.level > oldLevel) {
      pushAlert(s, AlertKind.reward, 'Level ${player.level} reached',
          'Rank ${player.rank.letter}, ${player.rank.title.toLowerCase()}.', at);
    }

    Extras.onQuestFinished(s, quest, at);
    final unlocked = _evaluateAchievements(s, at);

    return QuestResult(
      quest: quest,
      baseXp: base,
      streakBonusXp: bonus,
      levelBefore: oldLevel,
      levelAfter: player.level,
      rankBefore: oldRank,
      rankAfter: player.rank,
      streak: player.streak,
      achievements: unlocked,
      goldEarned: gold,
      boostXp: boostBonus,
      perkXp: perkXp,
      boostUsed: boostUsed,
      curseCut: curseCut,
      penaltyCleared: penaltyCleared,
      bossDamage: bossDamage,
      bossDefeated: bossDefeated,
      bossName: boss?.name,
      bossHpLeft: boss?.hp ?? 0,
      bossMaxHp: boss?.maxHp ?? 0,
      shieldEarned: shieldEarned,
    );
  }

  static void _addXp(AppState s, int amount, String label, String at) {
    final p = s.player!;
    if (amount <= 0) return;
    p.xp += amount;
    p.totalXp += amount;
    while (p.xp >= p.xpToNext) {
      p.xp -= p.xpToNext; // excess carries forward
      p.level++;
    }
    s.xpLog.insert(0, XpEvent(at, amount, label));
    if (s.xpLog.length > 100) s.xpLog.removeRange(100, s.xpLog.length);
  }

  static List<Achievement> _evaluateAchievements(AppState s, String at) {
    final p = s.player!;
    final unlocked = <Achievement>[];
    var again = true;
    while (again) {
      again = false;
      for (final a in achievements) {
        if (!p.achievements.containsKey(a.id) && a.earned(s)) {
          p.achievements[a.id] = at.substring(0, 10);
          unlocked.add(a);
          _addXp(s, a.xp, 'Achievement: ${a.title}', at);
          pushAlert(s, AlertKind.reward, 'Achievement: ${a.title}', a.description, at);
          again = true; // XP may have unlocked a level-based achievement
        }
      }
    }
    return unlocked;
  }

  // -------------------------------------------------------------------------
  // Read-only summaries
  // -------------------------------------------------------------------------

  static WeekStats weekStats(AppState s, String today) {
    var quests = 0;
    var minutes = 0;
    var xp = 0;
    for (final q in [...s.today, ...s.history]) {
      if (q.status != QuestStatus.completed) continue;
      final gap = dayGap(q.dateKey, today);
      if (gap >= 0 && gap < 7) {
        quests++;
        minutes += (q.minutes * q.progress).round();
        xp += q.xpEarned;
      }
    }
    return WeekStats(quests, minutes, xp);
  }

  static bool _anyPersonalBest(AppState s) =>
      s.today.any((q) => q.personalBests.isNotEmpty) ||
      s.history.any((q) => q.personalBests.isNotEmpty);

  /// The title shown under the player's name: the most advanced one they
  /// have earned, or a plain rank title.
  static String titleFor(Player p) {
    String? best;
    var bestKey = '';
    for (var i = 0; i < achievements.length; i++) {
      final a = achievements[i];
      final date = p.achievements[a.id];
      if (date == null || a.rewardTitle == null) continue;
      final key = '$date-${i.toString().padLeft(3, '0')}';
      if (key.compareTo(bestKey) > 0) {
        bestKey = key;
        best = a.rewardTitle;
      }
    }
    return best ?? '${p.rank.title} hunter';
  }

  static final List<Achievement> achievements = [
    Achievement('first_quest', 'First awakening', 'Complete your first quest.', 50,
        (s) => s.player!.questsCompleted >= 1),
    Achievement('quests_10', 'Ember of habit', 'Complete 10 quests.', 100,
        (s) => s.player!.questsCompleted >= 10),
    Achievement('quests_30', 'Tempered', 'Complete 30 quests.', 200,
        (s) => s.player!.questsCompleted >= 30,
        rewardTitle: 'The Tempered'),
    Achievement('streak_3', 'Three in a row', 'Stay active 3 days running.', 30,
        (s) => s.player!.bestStreak >= 3),
    Achievement('streak_7', 'Unbroken week', 'Stay active 7 days running.', 100,
        (s) => s.player!.bestStreak >= 7,
        rewardTitle: 'The Unbroken'),
    Achievement('streak_30', 'Iron routine', 'Stay active 30 days running.', 300,
        (s) => s.player!.bestStreak >= 30),
    Achievement('level_5', 'Rising hunter', 'Reach level 5.', 0,
        (s) => s.player!.level >= 5),
    Achievement('rank_c', 'C-rank awakening', 'Reach rank C.', 0,
        (s) => s.player!.level >= GameRules.ranks[2].minLevel,
        rewardTitle: 'Awakened'),
    Achievement('rank_b', 'B-rank awakening', 'Reach rank B.', 0,
        (s) => s.player!.level >= GameRules.ranks[3].minLevel),
    Achievement('recovery_5', 'Knows when to rest', 'Complete 5 recovery quests.', 75,
        (s) => s.player!.recoveryQuests >= 5),
    Achievement('comeback', 'Comeback hunter', 'Return after a break and finish a quest.', 75,
        (s) => s.player!.comebacks >= 1),
    Achievement('adaptable', 'Adaptable', 'Swap an exercise for one that suits you.', 20,
        (s) => s.player!.swapsUsed >= 1),
    Achievement('personal_best', 'Stronger than yesterday', 'Beat one of your own bests.', 50,
        _anyPersonalBest),
    Achievement('minutes_300', 'Five hours in', 'Log 300 active minutes.', 100,
        (s) => s.player!.activeMinutes >= 300),
    Achievement('strength_100', 'Forged', 'Earn 100 Strength points.', 100,
        (s) => (s.player!.attributes[Attribute.strength] ?? 0) >= 100),
    Achievement('endurance_100', 'Second wind', 'Earn 100 Endurance points.', 100,
        (s) => (s.player!.attributes[Attribute.endurance] ?? 0) >= 100),
    Achievement('streak_14', 'Ironclad', 'Stay active 14 days running.', 150,
        (s) => s.player!.bestStreak >= 14,
        rewardTitle: 'Ironclad'),
    Achievement('quests_100', 'Centurion', 'Complete 100 quests.', 400,
        (s) => s.player!.questsCompleted >= 100,
        rewardTitle: 'Centurion'),
    Achievement('level_10', 'Double digits', 'Reach level 10.', 100,
        (s) => s.player!.level >= 10),
    Achievement('emergency_1', 'First responder', 'Beat an emergency quest.', 60,
        (s) => s.player!.emergenciesDone >= 1),
    Achievement('emergency_5', 'On call', 'Beat 5 emergency quests.', 150,
        (s) => s.player!.emergenciesDone >= 5,
        rewardTitle: 'First Responder'),
    Achievement('redeemed', 'Redeemed', 'Clear a penalty quest.', 40,
        (s) => s.player!.penaltiesCleared >= 1,
        rewardTitle: 'The Redeemed'),
    Achievement('gate_5', 'Gatekeeper', 'Clear 5 gates.', 120,
        (s) => s.player!.gatesDone >= 5,
        rewardTitle: 'Gatekeeper'),
    Achievement('boss_1', 'Boss slayer', 'Defeat a weekly boss.', 200,
        (s) => s.player!.bossesDefeated >= 1,
        rewardTitle: 'Boss Slayer'),
    Achievement('boss_5', 'Warden of the gates', 'Defeat 5 weekly bosses.', 500,
        (s) => s.player!.bossesDefeated >= 5,
        rewardTitle: 'Gate Warden'),
    Achievement('pr_1', 'Stronger', 'Set a personal record on a lift.', 60,
        (s) => s.lifts.values.any((l) => l.length >= 2 && l.last.e1rm > l.take(l.length - 1).map((e) => e.e1rm).reduce((a, b) => a > b ? a : b))),
    Achievement('plan_done', 'Plan complete', 'Finish a multi-week plan.', 200,
        (s) => s.alerts.any((a) => a.title.startsWith('Plan complete'))),
    Achievement('skill_5', 'Specialist', 'Spend 5 skill points.', 80,
        (s) => Perks.spent(s.player!) >= 5),
    Achievement('water_7', 'Well hydrated', 'Reach your water goal on 7 days.', 80,
        (s) => s.player!.goldTotal > 0 && s.alerts.where((a) => a.title == 'Hydration goal reached').length >= 7),
    Achievement('gold_500', 'Treasure hunter', 'Earn 500 gold in total.', 100,
        (s) => s.player!.goldTotal >= 500),
  ];
}

enum HealthWorkoutKind { strength, interval, mindBody }

/// What changed when the player edited their equipment.
class EquipmentChange {
  const EquipmentChange({
    this.added = const {},
    this.removed = const {},
    this.questRebuilt = false,
    this.tasksSwapped = 0,
  });

  final Set<Equipment> added;
  final Set<Equipment> removed;
  final bool questRebuilt;
  final int tasksSwapped;

  bool get any => added.isNotEmpty || removed.isNotEmpty;
}

class ShopItem {
  const ShopItem({
    required this.id,
    required this.name,
    required this.description,
    required this.price,
  });
  final String id;
  final String name;
  final String description;
  final int price;
}

class EmergencyPlan {
  const EmergencyPlan(this.hour, this.minute);
  final int hour;
  final int minute;
}

class Achievement {
  const Achievement(this.id, this.title, this.description, this.xp, this.earned,
      {this.rewardTitle});
  final String id;
  final String? rewardTitle;
  final String title;
  final String description;
  final int xp;
  final bool Function(AppState) earned;
}

class QuestResult {
  const QuestResult({
    required this.quest,
    required this.baseXp,
    required this.streakBonusXp,
    required this.levelBefore,
    required this.levelAfter,
    required this.rankBefore,
    required this.rankAfter,
    required this.streak,
    required this.achievements,
    this.goldEarned = 0,
    this.boostXp = 0,
    this.boostUsed = false,
    this.curseCut = 0,
    this.perkXp = 0,
    this.penaltyCleared = false,
    this.bossDamage = 0,
    this.bossDefeated = false,
    this.bossName,
    this.bossHpLeft = 0,
    this.bossMaxHp = 0,
    this.shieldEarned = false,
  });

  final Quest quest;
  final int baseXp;
  final int streakBonusXp;
  final int levelBefore;
  final int levelAfter;
  final RankRule rankBefore;
  final RankRule rankAfter;
  final int streak;
  final List<Achievement> achievements;
  final int goldEarned;
  final int boostXp;
  final bool boostUsed;
  final int curseCut;
  final int perkXp;
  final bool penaltyCleared;
  final int bossDamage;
  final bool bossDefeated;
  final String? bossName;
  final int bossHpLeft;
  final int bossMaxHp;
  final bool shieldEarned;

  bool get leveledUp => levelAfter > levelBefore;
  bool get rankedUp => rankAfter.letter != rankBefore.letter;
  int get achievementXp => achievements.fold(0, (a, b) => a + b.xp);
}

class WeekStats {
  const WeekStats(this.quests, this.minutes, this.xp);
  final int quests;
  final int minutes;
  final int xp;
}
