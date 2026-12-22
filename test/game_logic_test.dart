import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:hunter_system/core/game_rules.dart';
import 'package:hunter_system/domain/backup.dart';
import 'package:hunter_system/domain/body_parts.dart';
import 'package:hunter_system/domain/engine.dart';
import 'package:hunter_system/domain/extras.dart';
import 'package:hunter_system/domain/heart.dart';
import 'package:hunter_system/domain/tracking_models.dart';
import 'package:hunter_system/domain/exercise_catalog.dart';
import 'package:hunter_system/domain/models.dart';
import 'package:hunter_system/domain/notification_planner.dart';
import 'package:hunter_system/domain/programs.dart';
import 'package:hunter_system/domain/quest_generator.dart';

Player newPlayer({
  ExperienceLevel experience = ExperienceLevel.beginner,
  FitnessGoal goal = FitnessGoal.generalFitness,
  Set<Equipment> equipment = const {},
  Set<Limitation> limitations = const {},
  int minutes = 15,
}) =>
    Player(
      name: 'Tester',
      experience: experience,
      goal: goal,
      equipment: {...equipment},
      minutes: minutes,
      limitations: {...limitations},
    );

String day(int n) => dateKey(DateTime.utc(2026, 1, 1).add(Duration(days: n)));

/// Completes every set of a quest and closes it.
QuestResult? completeAll(AppState s, Quest q) {
  for (var i = 0; i < q.tasks.length; i++) {
    while (!q.tasks[i].finished) {
      Engine.logSet(s, q, i, q.tasks[i].target);
    }
  }
  return Engine.finishQuest(s, q, at: '${q.dateKey}T10:00:00');
}

AppState freshState({Player? player}) {
  final s = AppState();
  Engine.startNewPlayer(s, player ?? newPlayer(), day(0));
  return s;
}

void main() {
  group('Game rules', () {
    test('XP needed grows with level', () {
      expect(GameRules.xpToNextLevel(1), 100);
      expect(GameRules.xpToNextLevel(2), greaterThan(GameRules.xpToNextLevel(1)));
    });

    test('rank follows level', () {
      expect(GameRules.rankForLevel(1).letter, 'E');
      expect(GameRules.rankForLevel(5).letter, 'D');
      expect(GameRules.rankForLevel(49).letter, 'A');
      expect(GameRules.rankForLevel(80).letter, 'S');
      expect(GameRules.nextRank(80), isNull);
    });

    test('streak bonus is capped', () {
      expect(GameRules.streakMultiplier(0), 1.0);
      expect(GameRules.streakMultiplier(500), lessThanOrEqualTo(1.2));
    });
  });

  group('Quest generator', () {
    test('never uses equipment the player lacks or loads a flagged area', () {
      for (final exp in ExperienceLevel.values) {
        for (final goal in FitnessGoal.values) {
          for (final minutes in GameRules.questDurations) {
            for (final limits in [
              <Limitation>{},
              {Limitation.knee},
              {Limitation.wrist, Limitation.shoulder},
              Limitation.values.toSet(),
            ]) {
              for (final gear in [<Equipment>{}, {Equipment.dumbbells}, Equipment.values.toSet()]) {
                final p = newPlayer(
                    experience: exp, goal: goal, minutes: minutes, limitations: limits, equipment: gear);
                for (var completed = 0; completed < 4; completed++) {
                  p.questsCompleted = completed;
                  final q = QuestGenerator.generate(player: p, date: day(completed));
                  expect(q.tasks.length, greaterThanOrEqualTo(3));
                  expect(q.xpReward, greaterThan(0));
                  for (final t in q.tasks) {
                    final e = ExerciseCatalog.byId(t.exerciseId);
                    expect(gear.containsAll(e.equipment), isTrue, reason: e.name);
                    expect(e.stresses.intersection(limits).isEmpty, isTrue, reason: e.name);
                  }
                }
              }
            }
          }
        }
      }
    });

    test('quest length tracks the requested duration', () {
      for (final exp in ExperienceLevel.values) {
        for (final minutes in GameRules.questDurations) {
          final p = newPlayer(experience: exp, minutes: minutes, equipment: Equipment.values.toSet());
          final q = QuestGenerator.generate(player: p, date: day(1));
          expect(q.minutes, lessThanOrEqualTo((minutes * 1.15).ceil()), reason: '$exp $minutes');
          expect(q.minutes, greaterThanOrEqualTo((minutes * 0.6).floor()), reason: '$exp $minutes');
        }
      }
    });

    test('beginners are not handed advanced exercises', () {
      final p = newPlayer(equipment: Equipment.values.toSet(), minutes: 45);
      final q = QuestGenerator.generate(player: p, date: day(2));
      for (final t in q.tasks) {
        expect(ExerciseCatalog.byId(t.exerciseId).difficulty, 1);
      }
    });

    test('reported pain forces a gentle recovery quest with safety guidance', () {
      final p = newPlayer(experience: ExperienceLevel.advanced, minutes: 45);
      final r = Readiness(dateKey: day(1), energy: 3, soreness: 1, sleep: 3, pain: true);
      final q = QuestGenerator.generate(
          player: p, date: day(1), readiness: r, focus: QuestFocus.upper);
      expect(q.isRecovery, isTrue);
      expect(q.safetyNote, isNotNull);
      expect(q.minutes, lessThanOrEqualTo(12));
    });

    test('low readiness schedules recovery', () {
      final r = Readiness(dateKey: day(1), energy: 1, soreness: 3, sleep: 1, pain: false);
      final q = QuestGenerator.generate(player: newPlayer(), date: day(1), readiness: r);
      expect(q.isRecovery, isTrue);
      expect(q.reason, isNotEmpty);
    });

    test('three training days in a row schedule recovery', () {
      final s = freshState();
      for (var d = 0; d < 3; d++) {
        Engine.rollover(s, day(d));
        expect(s.dailyQuest!.isRecovery, isFalse);
        completeAll(s, s.dailyQuest!);
      }
      Engine.rollover(s, day(3));
      expect(s.dailyQuest!.isRecovery, isTrue);
    });

    test('alternatives keep the movement pattern and respect limitations', () {
      final p = newPlayer(limitations: {Limitation.wrist});
      final alts = QuestGenerator.alternatives(p, ExerciseCatalog.byId('push_up'));
      expect(alts, isNotEmpty);
      for (final e in alts) {
        expect(e.pattern, MovementPattern.horizontalPush);
        expect(e.stresses.contains(Limitation.wrist), isFalse);
      }
    });

    test('every exercise id is unique', () {
      final ids = ExerciseCatalog.all.map((e) => e.id).toSet();
      expect(ids.length, ExerciseCatalog.all.length);
    });
  });

  group('Rewards', () {
    test('completing a quest pays XP once only', () {
      final s = freshState();
      final q = s.dailyQuest!;
      final result = completeAll(s, q)!;
      final xp = s.player!.totalXp;
      expect(result.baseXp, q.xpReward);
      expect(xp, greaterThanOrEqualTo(q.xpReward));
      expect(Engine.finishQuest(s, q, at: '${day(0)}T11:00:00'), isNull);
      expect(s.player!.totalXp, xp);
    });

    test('partial work earns proportional XP', () {
      final s = freshState();
      final q = s.dailyQuest!;
      Engine.logSet(s, q, 0, q.tasks[0].target);
      final result = Engine.finishQuest(s, q, at: '${day(0)}T10:00:00')!;
      expect(result.baseXp, lessThan(q.xpReward));
      expect(result.baseXp, greaterThan(0));
    });

    test('an untouched quest is missed, not completed, and costs nothing', () {
      final s = freshState();
      final q = s.dailyQuest!;
      expect(Engine.finishQuest(s, q, at: '${day(0)}T10:00:00'), isNull);
      expect(q.status, QuestStatus.missed);
      expect(s.player!.totalXp, 0);
    });

    test('excess XP carries into the next level', () {
      final s = freshState();
      final p = s.player!;
      p.xp = p.xpToNext - 1;
      completeAll(s, s.dailyQuest!);
      expect(p.level, greaterThanOrEqualTo(2));
      expect(p.xp, lessThan(p.xpToNext));
      expect(p.xp, greaterThan(0));
    });

    test('first quest unlocks the first achievement', () {
      final s = freshState();
      final result = completeAll(s, s.dailyQuest!)!;
      expect(result.achievements.map((a) => a.id).toList(), contains('first_quest'));
      expect(s.player!.achievements.containsKey('first_quest'), isTrue);
    });

    test('swapping an exercise keeps the quest fully completable', () {
      final s = freshState();
      final q = s.dailyQuest!;
      final index = q.tasks.indexWhere((t) => QuestGenerator.alternatives(
              s.player!, ExerciseCatalog.byId(t.exerciseId))
          .isNotEmpty);
      final alt = QuestGenerator.alternatives(
              s.player!, ExerciseCatalog.byId(q.tasks[index].exerciseId))
          .first;
      Engine.swapTask(s, q, index, alt.id);
      expect(q.tasks[index].exerciseId, alt.id);
      expect(q.tasks[index].swappedFrom, isNotNull);
      final result = completeAll(s, q)!;
      expect(result.baseXp, q.xpReward);
    });

    test('beating a previous best is recognised; the first entry is not', () {
      final s = freshState();
      final q = s.dailyQuest!;
      final i = q.tasks.indexWhere((t) =>
          t.sets >= 2 &&
          ExerciseCatalog.byId(t.exerciseId).category != ExerciseCategory.mobility);
      expect(Engine.logSet(s, q, i, 8), isFalse);
      expect(Engine.logSet(s, q, i, 11), isTrue);
      expect(q.personalBests, isNotEmpty);
    });

    test('bonus quests are capped per day and pay less', () {
      final s = freshState();
      expect(Engine.canAddBonusQuest(s), isFalse);
      completeAll(s, s.dailyQuest!);
      for (var i = 0; i < GameRules.maxBonusQuestsPerDay; i++) {
        final b = Engine.addBonusQuest(s, day(0), minutes: 10)!;
        expect(b.kind, QuestKind.bonus);
        completeAll(s, b);
      }
      expect(Engine.addBonusQuest(s, day(0), minutes: 10), isNull);
    });
  });

  group('Streaks and comebacks', () {
    test('consecutive days build a streak', () {
      final s = freshState();
      for (var d = 0; d < 3; d++) {
        Engine.rollover(s, day(d));
        completeAll(s, s.dailyQuest!);
      }
      expect(s.player!.streak, 3);
    });

    test('two quests on one day count once', () {
      final s = freshState();
      completeAll(s, s.dailyQuest!);
      completeAll(s, Engine.addBonusQuest(s, day(0), minutes: 10)!);
      expect(s.player!.streak, 1);
    });

    test('missing one day puts the streak at risk; a comeback quest saves it', () {
      final s = freshState();
      completeAll(s, s.dailyQuest!);
      Engine.rollover(s, day(1));
      completeAll(s, s.dailyQuest!);
      Engine.rollover(s, day(3)); // day 2 missed
      expect(Engine.streakAtRisk(s, day(3)), isTrue);
      expect(s.dailyQuest!.kind, QuestKind.comeback);
      expect(s.player!.streak, 2);
      completeAll(s, s.dailyQuest!);
      expect(s.player!.streak, 3);
      expect(s.player!.comebacks, 1);
    });

    test('a long break resets the streak but never removes XP or levels', () {
      final s = freshState();
      completeAll(s, s.dailyQuest!);
      final xp = s.player!.totalXp;
      final level = s.player!.level;
      Engine.rollover(s, day(10));
      expect(s.player!.streak, 0);
      expect(s.player!.totalXp, xp);
      expect(s.player!.level, level);
      expect(s.dailyQuest!.kind, QuestKind.comeback);
      expect(s.history.length, 1);
    });

    test('reporting pain protects the streak for that day', () {
      final s = freshState();
      completeAll(s, s.dailyQuest!);
      Engine.rollover(s, day(1));
      Engine.submitReadiness(
          s, Readiness(dateKey: day(1), energy: 1, soreness: 3, sleep: 1, pain: true));
      expect(s.dailyQuest!.isRecovery, isTrue);
      Engine.rollover(s, day(2)); // nothing done on day 1
      Engine.rollover(s, day(3));
      expect(s.player!.streak, 1);
      completeAll(s, s.dailyQuest!);
      expect(s.player!.streak, 2);
    });

    test('work left unfinished overnight is still credited', () {
      final s = freshState();
      final q = s.dailyQuest!;
      Engine.logSet(s, q, 0, q.tasks[0].target);
      Engine.rollover(s, day(1));
      expect(s.history.first.status, QuestStatus.completed);
      expect(s.player!.totalXp, greaterThan(0));
      expect(s.dailyQuest!.dateKey, day(1));
    });
  });

  group('Persistence', () {
    test('state survives a JSON round trip', () {
      final s = freshState(
          player: newPlayer(equipment: {Equipment.bands}, limitations: {Limitation.knee}));
      completeAll(s, s.dailyQuest!);
      Engine.rollover(s, day(1));
      Engine.submitReadiness(
          s, Readiness(dateKey: day(1), energy: 2, soreness: 2, sleep: 2, pain: false));
      final copy = AppState.fromJson(
          jsonDecode(jsonEncode(s.toJson())) as Map<String, dynamic>);
      expect(jsonEncode(copy.toJson()), jsonEncode(s.toJson()));
      expect(copy.player!.equipment.contains(Equipment.bands), isTrue);
      expect(copy.player!.limitations.contains(Limitation.knee), isTrue);
      expect(copy.history.length, 1);
    });
  });

  // -------------------------------------------------------------------------
  // Penalties, emergencies, boss, gates, shop, notifications
  // -------------------------------------------------------------------------

  /// Plays [days] days of full completion, one quest a day, ending on day
  /// [days] - 1 with that day's quest already closed. Returns the state.
  AppState trained(int days, {Player? player}) {
    final s = freshState(player: player);
    for (var d = 0; d < days; d++) {
      if (d > 0) Engine.rollover(s, day(d));
      completeAll(s, s.dailyQuest!);
    }
    return s;
  }

  group('Penalties', () {
    test('a missed daily quest costs XP, curses, and issues a penalty quest', () {
      final s = trained(5);
      s.player!.xp = 50;
      final level = s.player!.level;
      Engine.rollover(s, day(5)); // day 5 quest is now pending and untouched
      Engine.rollover(s, day(6)); // ...and missed
      final p = s.player!;
      expect(p.cursed, isTrue);
      expect(p.penaltiesTaken, 1);
      expect(p.xp, 30);
      expect(p.level, level);
      expect(s.penaltyQuest, isNotNull);
      expect(s.penaltyQuest!.xpReward, 0);
      expect(s.alerts.any((a) => a.kind == AlertKind.penalty), isTrue);
    });

    test('a penalty can never drop a level or push XP below zero', () {
      final s = trained(5);
      s.player!.xp = 5;
      final level = s.player!.level;
      Engine.rollover(s, day(5));
      Engine.rollover(s, day(6));
      expect(s.player!.xp, 0);
      expect(s.player!.level, level);
    });

    test('the opening days are a penalty-free grace period', () {
      final s = freshState();
      Engine.rollover(s, day(1));
      Engine.rollover(s, day(2));
      expect(s.player!.cursed, isFalse);
      expect(s.penaltyQuest, isNull);
    });

    test('a Streak Shield absorbs the penalty', () {
      final s = trained(5);
      s.player!.shields = 1;
      s.player!.xp = 50;
      Engine.rollover(s, day(5));
      Engine.rollover(s, day(6));
      expect(s.player!.shields, 0);
      expect(s.player!.cursed, isFalse);
      expect(s.player!.xp, 50);
    });

    test('a missed recovery day is never punished', () {
      final s = trained(5);
      Engine.rollover(s, day(5));
      Engine.submitReadiness(
        s,
        Readiness(dateKey: day(5), energy: 1, soreness: 3, sleep: 1, pain: false),
      );
      expect(s.dailyQuest!.isRecovery, isTrue);
      Engine.rollover(s, day(6));
      expect(s.player!.cursed, isFalse);
      expect(s.player!.penaltiesTaken, 0);
    });

    test('bonus quests and gates are never punished', () {
      final s = trained(5);
      s.player!.xp = 50;
      Engine.rollover(s, day(5));
      completeAll(s, s.dailyQuest!);
      final bonus = Engine.addBonusQuest(s, day(5), minutes: 10)!;
      expect(bonus.status, QuestStatus.pending);
      Engine.rollover(s, day(6));
      expect(s.player!.penaltiesTaken, 0);
    });

    test('clearing the penalty quest lifts the curse', () {
      final s = trained(5);
      Engine.rollover(s, day(5));
      Engine.rollover(s, day(6));
      expect(s.player!.cursed, isTrue);
      final pq = s.penaltyQuest!;
      final result = completeAll(s, pq)!;
      expect(pq.xpEarned, 0);
      expect(result.penaltyCleared, isTrue);
      expect(s.player!.cursed, isFalse);
      expect(s.player!.penaltiesCleared, 1);
    });

    test('a half-done penalty quest does not lift the curse', () {
      final s = trained(5);
      Engine.rollover(s, day(5));
      Engine.rollover(s, day(6));
      final pq = s.penaltyQuest!;
      Engine.logSet(s, pq, 0, pq.tasks[0].target);
      final result = Engine.finishQuest(s, pq, at: '${day(6)}T10:00:00')!;
      expect(result.penaltyCleared, isFalse);
      expect(s.player!.cursed, isTrue);
    });

    test('a curse trims XP on the next quest', () {
      final s = trained(5);
      Engine.rollover(s, day(5));
      Engine.rollover(s, day(6));
      final result = completeAll(s, s.dailyQuest!)!;
      expect(result.curseCut, greaterThan(0));
      expect(
        s.dailyQuest!.xpEarned,
        result.baseXp + result.streakBonusXp - result.curseCut,
      );
    });

    test('reporting pain removes a pending penalty quest', () {
      final s = trained(5);
      Engine.rollover(s, day(5));
      Engine.rollover(s, day(6));
      expect(s.penaltyQuest, isNotNull);
      Engine.submitReadiness(
        s,
        Readiness(dateKey: day(6), energy: 2, soreness: 2, sleep: 2, pain: true),
      );
      expect(s.penaltyQuest, isNull);
    });
  });

  /// Finds the first day on or after [from] with an emergency planned.
  int emergencyDay(Player p, int from) {
    for (var d = from; d < from + 120; d++) {
      if (Engine.emergencyPlan(p, day(d)) != null) return d;
    }
    throw StateError('no emergency found');
  }

  DateTime at(int dayNumber, int hour, int minute) {
    final d = parseDateKey(day(dayNumber));
    return DateTime(d.year, d.month, d.day, hour, minute);
  }

  group('Emergency quests', () {
    test('plans are stable and fall in the evening window', () {
      final p = newPlayer()..createdKey = day(0);
      final d = emergencyDay(p, 5);
      final a = Engine.emergencyPlan(p, day(d))!;
      final b = Engine.emergencyPlan(p, day(d))!;
      expect(a.hour, b.hour);
      expect(a.minute, b.minute);
      expect(a.hour, greaterThanOrEqualTo(GameRules.emergencyEarliestHour));
      expect(a.hour, lessThanOrEqualTo(GameRules.emergencyLatestHour));
      expect(Engine.emergencyPlan(p, day(0)), isNull);
    });

    test('one spawns at its time with a deadline and a banner alert', () {
      final s = freshState();
      final d = emergencyDay(s.player!, 5);
      final plan = Engine.emergencyPlan(s.player!, day(d))!;
      Engine.tick(s, at(d, 8, 0));
      expect(s.emergencyQuest, isNull);
      Engine.tick(s, at(d, plan.hour, plan.minute));
      final q = s.emergencyQuest!;
      expect(q.isTimed, isTrue);
      expect(q.kind, QuestKind.emergency);
      expect(q.deadlineAt!.isAfter(at(d, plan.hour, plan.minute)), isTrue);
      expect(s.alerts.first.banner, isTrue);
      // It does not spawn twice.
      Engine.tick(s, at(d, plan.hour, plan.minute + 1 > 59 ? 59 : plan.minute + 1));
      expect(s.today.where((x) => x.kind == QuestKind.emergency).length, 1);
    });

    test('ignoring it costs a little XP but does not curse', () {
      final s = freshState();
      final d = emergencyDay(s.player!, 5);
      final plan = Engine.emergencyPlan(s.player!, day(d))!;
      Engine.tick(s, at(d, plan.hour, plan.minute));
      s.player!.xp = 40;
      final deadline = s.emergencyQuest!.deadlineAt!;
      Engine.tick(s, deadline.add(const Duration(minutes: 1)));
      expect(s.emergencyQuest!.status, QuestStatus.missed);
      expect(s.player!.xp, 40 - GameRules.missedEmergencyXpPenalty);
      expect(s.player!.cursed, isFalse);
    });

    test('beating it pays extra and counts toward achievements', () {
      final s = freshState();
      final d = emergencyDay(s.player!, 5);
      final plan = Engine.emergencyPlan(s.player!, day(d))!;
      Engine.tick(s, at(d, plan.hour, plan.minute));
      final q = s.emergencyQuest!;
      final goldBefore = s.player!.gold;
      final result = completeAll(s, q)!;
      expect(q.status, QuestStatus.completed);
      expect(s.player!.emergenciesDone, 1);
      expect(result.goldEarned, greaterThanOrEqualTo(GameRules.emergencyBonusGold));
      expect(s.player!.gold, greaterThan(goldBefore));
      expect(s.player!.achievements.containsKey('emergency_1'), isTrue);
    });

    test('no emergency while resting or on a recovery day', () {
      final s = freshState();
      final d = emergencyDay(s.player!, 5);
      final plan = Engine.emergencyPlan(s.player!, day(d))!;
      Engine.tick(s, at(d, 7, 0));
      Engine.submitReadiness(
        s,
        Readiness(dateKey: day(d), energy: 2, soreness: 2, sleep: 2, pain: true),
      );
      Engine.tick(s, at(d, plan.hour, plan.minute));
      expect(s.emergencyQuest, isNull);
    });
  });

  group('Weekly boss', () {
    test('a new player meets a boss with HP scaled to level', () {
      final s = freshState();
      expect(s.boss, isNotNull);
      expect(s.boss!.hp, s.boss!.maxHp);
      expect(s.boss!.maxHp, Engine.bossHpFor(s.player!));
    });

    test('finished quests deal their XP as damage', () {
      final s = freshState();
      final hp = s.boss!.hp;
      final result = completeAll(s, s.dailyQuest!)!;
      expect(result.bossDamage, s.dailyQuest!.xpEarned);
      expect(s.boss!.hp, hp - result.bossDamage);
    });

    test('defeating it pays gold, XP and a shield once', () {
      final s = freshState();
      s.boss!.hp = 5;
      final gold = s.player!.gold;
      final result = completeAll(s, s.dailyQuest!)!;
      expect(result.bossDefeated, isTrue);
      expect(s.boss!.defeated, isTrue);
      expect(s.player!.bossesDefeated, 1);
      expect(s.player!.gold - gold, greaterThanOrEqualTo(GameRules.bossRewardGold));
      expect(s.player!.shields, greaterThanOrEqualTo(1));
      expect(s.player!.achievements.containsKey('boss_1'), isTrue);
    });

    test('a new week brings a new boss and the old one escapes', () {
      final s = freshState();
      final first = s.boss!.weekKey;
      Engine.rollover(s, day(8));
      expect(s.boss!.weekKey, isNot(first));
      expect(s.alerts.any((a) => a.kind == AlertKind.boss && a.title.contains('escaped')),
          isTrue);
    });
  });

  group('Gates', () {
    test('are locked until the daily quest is done', () {
      final s = freshState();
      final gate = Programs.byId('desk_break')!;
      expect(Engine.gateLockReason(s, gate), isNotNull);
      completeAll(s, s.dailyQuest!);
      expect(Engine.gateLockReason(s, gate), isNull);
    });

    test('respect level, equipment and the daily limit', () {
      final s = freshState();
      completeAll(s, s.dailyQuest!);
      expect(Engine.gateLockReason(s, Programs.byId('dumbbell_gate')!), isNotNull);
      for (var i = 0; i < GameRules.maxGatesPerDay; i++) {
        final q = Engine.enterGate(s, day(0), 'desk_break');
        expect(q, isNotNull);
        completeAll(s, q!);
      }
      expect(Engine.enterGate(s, day(0), 'desk_break'), isNull);
    });

    test('never use equipment the player lacks or a flagged body area', () {
      final p = newPlayer(limitations: {Limitation.knee, Limitation.wrist});
      p.level = 10;
      final s = freshState(player: p);
      completeAll(s, s.dailyQuest!);
      for (final program in Programs.all) {
        if (Engine.gateLockReason(s, program) != null) continue;
        final q = Engine.enterGate(s, day(0), program.id);
        if (q == null) continue;
        for (final t in q.tasks) {
          final e = ExerciseCatalog.byId(t.exerciseId);
          expect(p.equipment.containsAll(e.equipment), isTrue, reason: '${program.id}/${e.id}');
          expect(e.stresses.intersection(p.limitations).isEmpty, isTrue,
              reason: '${program.id}/${e.id}');
        }
        completeAll(s, q);
        if (s.gatesToday >= GameRules.maxGatesPerDay) break;
      }
    });

    test('pay less than the daily quest rate', () {
      final s = freshState();
      s.player!.level = 5;
      completeAll(s, s.dailyQuest!);
      final q = Engine.enterGate(s, day(0), 'living_room_hiit')!;
      final perMinute = q.xpReward / q.minutes;
      expect(perMinute, lessThanOrEqualTo(GameRules.xpPerTrainingMinute));
    });
  });

  group('Shop', () {
    test('buying needs gold and respects the cap', () {
      final s = freshState();
      expect(Engine.buy(s, 'shield'), isFalse);
      s.player!.gold = 1000;
      expect(Engine.buy(s, 'shield'), isTrue);
      expect(s.player!.shields, 1);
      expect(s.player!.gold, 1000 - GameRules.shieldPrice);
      s.player!.shields = GameRules.maxShields;
      expect(Engine.buy(s, 'shield'), isFalse);
    });

    test('an XP boost is used automatically and adds 50%', () {
      final plain = freshState();
      final plainResult = completeAll(plain, plain.dailyQuest!)!;
      final boosted = freshState();
      boosted.player!.boosts = 1;
      final result = completeAll(boosted, boosted.dailyQuest!)!;
      expect(result.boostUsed, isTrue);
      expect(boosted.player!.boosts, 0);
      expect(result.boostXp, greaterThan(0));
      expect(boosted.dailyQuest!.xpEarned, greaterThan(plain.dailyQuest!.xpEarned));
      expect(plainResult.boostUsed, isFalse);
    });

    test('gold follows XP earned', () {
      final s = freshState();
      final r = completeAll(s, s.dailyQuest!)!;
      expect(r.goldEarned, greaterThan(0));
      expect(s.player!.gold, r.goldEarned);
    });

    test('every 7th streak day earns a shield', () {
      final s = trained(7);
      expect(s.player!.streak, 7);
      expect(s.player!.shields, greaterThanOrEqualTo(1));
    });
  });

  group('Notification planner', () {
    test('plans a reminder for each day, sorted, within the cap', () {
      final s = freshState();
      final now = at(0, 7, 0);
      final plan = NotificationPlanner.plan(s, now);
      expect(plan, isNotEmpty);
      expect(plan.length, lessThanOrEqualTo(60));
      for (var i = 1; i < plan.length; i++) {
        expect(plan[i].at.isBefore(plan[i - 1].at), isFalse);
      }
      expect(plan.every((n) => n.at.isAfter(now)), isTrue);
      expect(plan.map((n) => n.id).toSet().length, plan.length);
    });

    test('finishing the daily quest removes today\'s reminders', () {
      final s = freshState();
      final now = at(0, 7, 0);
      final before = NotificationPlanner.plan(s, now);
      completeAll(s, s.dailyQuest!);
      final after = NotificationPlanner.plan(s, now);
      bool today(PlannedNotification n) =>
          n.at.year == now.year && n.at.month == now.month && n.at.day == now.day &&
          n.channel == 'quests';
      expect(before.any(today), isTrue);
      expect(after.any(today), isFalse);
    });

    test('announces emergencies in advance and nothing when switched off', () {
      final s = freshState();
      final plan = NotificationPlanner.plan(s, at(0, 7, 0));
      final expected = [
        for (var d = 0; d < NotificationPlanner.horizonDays; d++)
          if (Engine.emergencyPlan(s.player!, day(d)) != null) d
      ];
      expect(plan.where((n) => n.channel == 'emergency').length, expected.length);
      s.player!.notifications = false;
      expect(NotificationPlanner.plan(s, at(0, 7, 0)), isEmpty);
    });

    test('warns about the boss on Sunday and about a curse', () {
      final s = trained(5);
      Engine.rollover(s, day(5));
      Engine.rollover(s, day(6));
      final plan = NotificationPlanner.plan(s, at(6, 7, 0));
      expect(plan.any((n) => n.channel == 'penalty'), isTrue);
      expect(plan.any((n) => n.channel == 'boss'), isTrue);
    });
  });

  group('Persistence and titles', () {
    test('the new state survives a JSON round trip', () {
      final s = trained(5);
      Engine.rollover(s, day(5));
      Engine.rollover(s, day(6));
      s.player!.gold = 77;
      s.player!.shields = 2;
      final back = AppState.fromJson(
        jsonDecode(jsonEncode(s.toJson())) as Map<String, dynamic>,
      );
      expect(back.player!.gold, 77);
      expect(back.player!.shields, 2);
      expect(back.player!.cursed, s.player!.cursed);
      expect(back.boss!.name, s.boss!.name);
      expect(back.alerts.length, s.alerts.length);
      expect(back.penaltyQuest, isNotNull);
    });

    test('an old save without the new fields still loads', () {
      final s = freshState();
      final json = s.toJson();
      (json['player'] as Map<String, dynamic>)
        ..remove('gold')
        ..remove('cursed')
        ..remove('reminderHour');
      json
        ..remove('alerts')
        ..remove('boss');
      final back = AppState.fromJson(jsonDecode(jsonEncode(json)) as Map<String, dynamic>);
      expect(back.player!.gold, 0);
      expect(back.player!.reminderHour, GameRules.defaultReminderHour);
      expect(back.boss, isNull);
      Engine.rollover(back, day(0));
      expect(back.boss, isNotNull);
    });

    test('titles come from the most advanced earned achievement', () {
      final p = newPlayer();
      expect(Engine.titleFor(p), 'Beginner hunter');
      p.achievements['streak_7'] = day(7);
      expect(Engine.titleFor(p), 'The Unbroken');
      p.achievements['boss_1'] = day(9);
      expect(Engine.titleFor(p), 'Boss Slayer');
    });
  });

  group('Health sync', () {
    test('steps pay 1 gold per 1,000, once, and only ever go up', () {
      final s = freshState();
      expect(Engine.claimStepGold(s, day(0), 900), 0);
      expect(Engine.claimStepGold(s, day(0), 2500), 2);
      expect(s.player!.gold, 2);
      expect(Engine.claimStepGold(s, day(0), 2500), 0);
      expect(Engine.claimStepGold(s, day(0), 1000), 0); // lower reading: no refund
      expect(s.player!.gold, 2);
      expect(Engine.claimStepGold(s, day(0), 4100), 2);
      expect(s.player!.gold, 4);
    });

    test('is capped each day and resets the next', () {
      final s = freshState();
      Engine.claimStepGold(s, day(0), 50000);
      expect(s.player!.gold, GameRules.maxStepGoldPerDay);
      expect(Engine.claimStepGold(s, day(0), 90000), 0);
      expect(Engine.claimStepGold(s, day(1), 3000), 3);
      expect(s.player!.gold, GameRules.maxStepGoldPerDay + 3);
    });

    test('ignores empty readings and logs a reward alert', () {
      final s = freshState();
      expect(Engine.claimStepGold(s, day(0), 0), 0);
      expect(Engine.claimStepGold(s, day(0), -5), 0);
      Engine.claimStepGold(s, day(0), 3000);
      expect(s.alerts.first.kind, AlertKind.reward);
    });

    test('quests map to a sensible workout type and duration', () {
      final s = freshState();
      final q = s.dailyQuest!;
      expect(Engine.workoutMinutes(q), greaterThanOrEqualTo(1));
      for (final focus in QuestFocus.values) {
        final json = q.toJson()..['focus'] = focus.name;
        final copy = Quest.fromJson(json);
        final kind = Engine.workoutKindFor(copy);
        if (focus == QuestFocus.cardio) expect(kind, HealthWorkoutKind.interval);
        if (focus == QuestFocus.recovery || focus == QuestFocus.mobility) {
          expect(kind, HealthWorkoutKind.mindBody);
        }
      }
    });

    test('the sync switch and step claim survive a save', () {
      final s = freshState();
      s.player!.healthSync = true;
      Engine.claimStepGold(s, day(0), 2000);
      final back = AppState.fromJson(jsonDecode(jsonEncode(s.toJson())) as Map<String, dynamic>);
      expect(back.player!.healthSync, isTrue);
      expect(back.player!.stepGoldClaimed, 2);
      expect(back.player!.stepGoldKey, day(0));
    });
  });

  String flipChar(String code, int i) =>
      code.substring(0, i) + (code[i] == 'A' ? 'B' : 'A') + code.substring(i + 1);

  group('Backup codes', () {
    test('a code restores the whole save', () {
      final s = trained(5);
      Engine.rollover(s, day(5));
      Engine.rollover(s, day(6));
      s.player!.gold = 321;
      final code = Backup.encode(s);
      expect(code.startsWith('HSBK1.'), isTrue);
      final back = Backup.decode(code);
      expect(back.player!.name, s.player!.name);
      expect(back.player!.gold, 321);
      expect(back.player!.cursed, s.player!.cursed);
      expect(back.history.length, s.history.length);
      expect(back.boss!.name, s.boss!.name);
      expect(back.alerts.length, s.alerts.length);
    });

    test('survives spaces, line breaks and quotes added by copying', () {
      final code = Backup.encode(freshState());
      final messy = '  "${code.substring(0, 40)}\n${code.substring(40)}"  ';
      expect(Backup.decode(messy).player, isNotNull);
    });

    test('rejects empty, foreign, cut-off and edited codes with a clear message', () {
      final code = Backup.encode(freshState());
      for (final bad in [
        '',
        '   ',
        'hello world',
        'HSBK2.abc.def',
        code.substring(0, code.length - 12),
        flipChar(code, code.length - 40),
      ]) {
        try {
          Backup.decode(bad);
          fail('accepted: $bad');
        } on FormatException catch (e) {
          expect(e.message, isNotEmpty);
        }
      }
    });

    test('a backup with no hunter is refused', () {
      final empty = AppState();
      try {
        Backup.decode(Backup.encode(empty));
        fail('accepted an empty save');
      } on FormatException catch (e) {
        expect(e.message, contains('no hunter'));
      }
    });
  });

  group('Rest day', () {
    test('keeps the streak, costs nothing, and does not extend it', () {
      final s = trained(5); // streak 5, day 4 done
      Engine.rollover(s, day(5));
      s.player!.xp = 50;
      expect(Engine.takeRestDay(s, day(5)), isTrue);
      Engine.rollover(s, day(6));
      expect(s.player!.cursed, isFalse);
      expect(s.player!.xp, 50);
      expect(s.player!.streak, 5);
      completeAll(s, s.dailyQuest!);
      expect(s.player!.streak, 6);
    });

    test('is limited to once a week and resets on Monday', () {
      final s = trained(1);
      Engine.rollover(s, day(1));
      final firstWeek = Engine.weekKeyFor(day(1));
      expect(Engine.takeRestDay(s, day(1)), isTrue);
      Engine.rollover(s, day(2));
      if (Engine.weekKeyFor(day(2)) == firstWeek) {
        expect(Engine.canTakeRestDay(s, day(2)), isFalse);
      }
      Engine.rollover(s, day(9));
      expect(Engine.weekKeyFor(day(9)), isNot(firstWeek));
      expect(Engine.canTakeRestDay(s, day(9)), isTrue);
    });

    test('is not allowed once the quest has started or is finished', () {
      final s = freshState();
      final q = s.dailyQuest!;
      Engine.logSet(s, q, 0, q.tasks[0].target);
      expect(Engine.canTakeRestDay(s, day(0)), isFalse);
      final t = freshState();
      completeAll(t, t.dailyQuest!);
      expect(Engine.canTakeRestDay(t, day(0)), isFalse);
    });

    test('blocks emergencies and penalty quests that day, and reminders', () {
      final s = trained(5);
      Engine.rollover(s, day(5));
      Engine.rollover(s, day(6)); // miss day 5 -> cursed
      expect(s.penaltyQuest, isNotNull);
      expect(Engine.takeRestDay(s, day(6)), isTrue);
      expect(s.penaltyQuest, isNull);
      final plan = NotificationPlanner.plan(s, at(6, 7, 0));
      bool today(PlannedNotification n) => n.at.day == at(6, 7, 0).day && n.channel != 'boss';
      expect(plan.where((n) => today(n) && n.channel == 'quests').isEmpty, isTrue);
    });
  });

  group('Equipment changes', () {
    test('buying gear rebuilds an untouched daily quest and unlocks exercises', () {
      final s = freshState();
      final before = s.dailyQuest!.id;
      final change = Engine.setEquipment(
        s,
        {Equipment.dumbbells, Equipment.bands, Equipment.bench},
        day(0),
      );
      expect(change.any, isTrue);
      expect(change.added.length, 3);
      expect(change.questRebuilt, isTrue);
      expect(s.dailyQuest!.id, isNot(before));
      expect(s.player!.equipment.contains(Equipment.dumbbells), isTrue);
      for (final t in s.dailyQuest!.tasks) {
        final e = ExerciseCatalog.byId(t.exerciseId);
        expect(e.equipment.every(s.player!.equipment.contains), isTrue, reason: e.id);
      }
    });

    test('a quest already started is not rebuilt', () {
      final s = freshState();
      final q = s.dailyQuest!;
      Engine.logSet(s, q, 0, q.tasks[0].target);
      final change = Engine.setEquipment(s, {Equipment.dumbbells}, day(0));
      expect(change.any, isTrue);
      expect(change.questRebuilt, isFalse);
      expect(identical(s.dailyQuest, q), isTrue);
    });

    test('no change means nothing happens', () {
      final s = freshState();
      final id = s.dailyQuest!.id;
      final change = Engine.setEquipment(s, {}, day(0));
      expect(change.any, isFalse);
      expect(s.dailyQuest!.id, id);
    });

    test('removing gear swaps the exercises that need it, but not finished ones', () {
      final p = newPlayer(equipment: {Equipment.dumbbells, Equipment.bands, Equipment.bench});
      p.level = 6;
      final s = freshState(player: p);
      completeAll(s, s.dailyQuest!);
      final gate = Engine.enterGate(s, day(0), 'dumbbell_gate')!;
      expect(Engine.equipmentUsedBy(gate).contains(Equipment.dumbbells), isTrue);
      final change = Engine.setEquipment(s, {}, day(0));
      expect(change.removed.length, 3);
      expect(change.tasksSwapped, greaterThanOrEqualTo(1));
      expect(gate.tasks, isNotEmpty);
      expect(Engine.unusableExercises(s.player!, gate).length,
          lessThan(Engine.unusableExercises(
              newPlayer(equipment: {Equipment.dumbbells}), gate).length + 1));
    });

    test('the checklist is on by default and survives a save', () {
      final s = freshState();
      expect(s.player!.preWorkoutChecklist, isTrue);
      s.player!.preWorkoutChecklist = false;
      final back = AppState.fromJson(jsonDecode(jsonEncode(s.toJson())) as Map<String, dynamic>);
      expect(back.player!.preWorkoutChecklist, isFalse);
    });
  });

  group('Lift logging', () {
    test('flags a personal record only when the estimated max goes up', () {
      final s = freshState();
      expect(Extras.logLift(s, 'barbell_back_squat', 60, 8, day(0)).isPR, isFalse); // first ever
      expect(Extras.logLift(s, 'barbell_back_squat', 60, 8, day(1)).isPR, isFalse);
      expect(Extras.logLift(s, 'barbell_back_squat', 65, 8, day(2)).isPR, isTrue);
      expect(Extras.logLift(s, 'barbell_back_squat', 50, 5, day(3)).isPR, isFalse);
      expect(s.alerts.first.kind, AlertKind.reward);
    });

    test('suggests more weight only after hitting every target rep', () {
      final s = freshState();
      Extras.logLift(s, 'barbell_back_squat', 60, 8, day(0));
      Extras.logLift(s, 'barbell_back_squat', 60, 8, day(0));
      expect(Extras.suggestWeight(s, 'barbell_back_squat', targetReps: 8), 62.5);
      Extras.logLift(s, 'barbell_back_squat', 62.5, 8, day(1));
      Extras.logLift(s, 'barbell_back_squat', 62.5, 6, day(1)); // missed reps
      expect(Extras.suggestWeight(s, 'barbell_back_squat', targetReps: 8), 62.5);
      expect(Extras.suggestWeight(s, 'leg_press', targetReps: 10), isNull);
    });

    test('units convert and the step suits the equipment', () {
      expect(Extras.formatWeight(100, true), '220.5 lb');
      expect(Extras.formatWeight(20, false), '20 kg');
      expect(Extras.stepFor(ExerciseCatalog.byId('leg_press'), false), 5);
      expect(Extras.stepFor(ExerciseCatalog.byId('barbell_curl'), true), 5);
      expect(Extras.isWeighted(ExerciseCatalog.byId('db_curl')), isTrue);
      expect(Extras.isWeighted(ExerciseCatalog.byId('push_up')), isFalse);
    });

    test('lifts and measurements survive a save', () {
      final s = freshState();
      Extras.logLift(s, 'db_curl', 12, 10, day(0));
      Extras.addMeasurement(s, const Measurement(date: '2026-01-02', weightKg: 80, waistCm: 90));
      Extras.addMeasurement(s, const Measurement(date: '2026-01-02', weightKg: 79.5));
      expect(s.measurements.length, 1);
      final back = AppState.fromJson(jsonDecode(jsonEncode(s.toJson())) as Map<String, dynamic>);
      expect(back.lifts['db_curl']!.first.kg, 12);
      expect(back.measurements.first.weightKg, 79.5);
      expect(Extras.personalBests(back).length, 1);
    });
  });

  group('Routines', () {
    test('a saved routine runs as a quest with the chosen sets and reps', () {
      final s = freshState();
      completeAll(s, s.dailyQuest!);
      final r = Routine(id: 'r1', name: 'Push day', items: [
        RoutineItem(exerciseId: 'push_up', sets: 4, target: 12),
        RoutineItem(exerciseId: 'plank', sets: 2, target: 45),
      ]);
      Extras.saveRoutine(s, r);
      final q = Extras.enterRoutine(s, day(0), 'r1')!;
      expect(q.title, 'Push day');
      expect(q.tasks.length, 2);
      expect(q.tasks[0].sets, 4);
      expect(q.tasks[0].target, 12);
      expect(q.tasks[1].target, 45);
      expect(q.kind, QuestKind.gate);
    });

    test('is locked until the daily quest is done, and when empty', () {
      final s = freshState();
      Extras.saveRoutine(s, Routine(id: 'r2', name: 'x', items: [RoutineItem(exerciseId: 'push_up')]));
      expect(Extras.enterRoutine(s, day(0), 'r2'), isNull);
      completeAll(s, s.dailyQuest!);
      Extras.saveRoutine(s, Routine(id: 'empty', name: 'none'));
      expect(Extras.enterRoutine(s, day(0), 'empty'), isNull);
      expect(Extras.enterRoutine(s, day(0), 'r2'), isNotNull);
      Extras.deleteRoutine(s, 'r2');
      expect(s.routines.length, 1);
    });

    test('gear the player lacks is swapped out', () {
      final s = freshState();
      completeAll(s, s.dailyQuest!);
      Extras.saveRoutine(s, Routine(id: 'g', name: 'Gym', items: [
        RoutineItem(exerciseId: 'barbell_back_squat'),
      ]));
      final q = Extras.enterRoutine(s, day(0), 'g')!;
      expect(Engine.unusableExercises(s.player!, q), isEmpty);
    });
  });

  group('Plans', () {
    test('every plan builds every session with real exercises', () {
      for (final plan in Plans.all) {
        for (var i = 0; i < plan.sessions; i++) {
          final tasks = plan.build(i);
          expect(tasks, isNotEmpty, reason: '${plan.id} #$i');
          for (final t in tasks) {
            expect(t.sets, greaterThan(0));
            expect(t.target, greaterThan(0));
            ExerciseCatalog.byId(t.exerciseId);
          }
        }
      }
    });

    test('push-up plan ramps from 5 to 20 reps', () {
      final plan = Plans.byId('pushup20')!;
      expect(plan.build(0).first.target, 5);
      expect(plan.build(plan.sessions - 1).first.target, 20);
    });

    test('finishing sessions advances the plan, then completes it', () {
      final s = freshState();
      expect(Extras.startPlan(s, 'plank2min'), isTrue);
      completeAll(s, s.dailyQuest!);
      final plan = Plans.byId('plank2min')!;
      for (var i = 0; i < plan.sessions; i++) {
        // Free up the daily cap between sessions.
        s.today.removeWhere((q) => q.kind == QuestKind.gate);
        final q = Extras.enterPlanSession(s, day(0));
        expect(q, isNotNull, reason: 'session $i');
        expect(s.player!.planDone, i);
        completeAll(s, q!);
      }
      expect(s.player!.activePlanId, '');
      expect(s.alerts.any((a) => a.title.startsWith('Plan complete')), isTrue);
    });

    test('a half-done session does not count', () {
      final s = freshState();
      Extras.startPlan(s, 'plank2min');
      completeAll(s, s.dailyQuest!);
      final q = Extras.enterPlanSession(s, day(0))!;
      Engine.logSet(s, q, 0, q.tasks[0].target);
      Engine.finishQuest(s, q, at: '${day(0)}T10:00:00');
      expect(s.player!.planDone, 0);
    });
  });

  group('Water', () {
    test('adds up, resets each day, and pays once at the goal', () {
      final s = freshState();
      expect(Extras.addWater(s, day(0), 1000), 0);
      expect(Extras.waterToday(s, day(0)), 1000);
      final gold = s.player!.gold;
      expect(Extras.addWater(s, day(0), 1000), Extras.waterGold);
      expect(Extras.addWater(s, day(0), 500), 0);
      expect(s.player!.gold, gold + Extras.waterGold);
      expect(Extras.waterToday(s, day(1)), 0);
      Extras.addWater(s, day(1), -500);
      expect(Extras.waterToday(s, day(1)), 0);
    });
  });

  group('Skill tree', () {
    test('a point is earned each level and spent one rank at a time', () {
      final p = newPlayer();
      expect(Perks.free(p), 0);
      p.level = 4;
      expect(Perks.free(p), 3);
      expect(Perks.upgrade(p, 'second_wind'), isTrue);
      expect(Perks.rank(p, 'second_wind'), 1);
      expect(Perks.free(p), 2);
      p.level = 2;
      expect(Perks.free(p), 0);
      expect(Perks.upgrade(p, 'treasure'), isFalse);
    });

    test('ranks stop at their maximum', () {
      final p = newPlayer()..level = 30;
      for (var i = 0; i < 10; i++) {
        Perks.upgrade(p, 'guardian');
      }
      expect(Perks.rank(p, 'guardian'), 3);
      expect(Perks.shieldCap(p), GameRules.maxShields + 3);
    });

    test('Second Wind adds XP and Treasure Hunter adds gold', () {
      final plain = freshState();
      completeAll(plain, plain.dailyQuest!);
      final p = newPlayer()..level = 20;
      p.perks['second_wind'] = 5;
      p.perks['treasure'] = 3;
      final boosted = freshState(player: p);
      final r = completeAll(boosted, boosted.dailyQuest!)!;
      expect(r.perkXp, greaterThan(0));
      expect(boosted.dailyQuest!.xpEarned, greaterThan(plain.dailyQuest!.xpEarned));
      expect(boosted.dailyQuest!.goldEarned, greaterThanOrEqualTo(plain.dailyQuest!.goldEarned));
    });

    test('Iron Will shrinks the missed-quest penalty', () {
      final s = trained(5);
      s.player!.perks['iron_will'] = 2;
      s.player!.xp = 50;
      Engine.rollover(s, day(5));
      Engine.rollover(s, day(6));
      expect(s.player!.xp, 50 - (GameRules.missedQuestXpPenalty - 10));
    });

    test('resetting refunds points for gold, and needs the gold', () {
      final p = newPlayer()..level = 5;
      Perks.upgrade(p, 'treasure');
      expect(Perks.reset(p), isFalse);
      p.gold = 150;
      expect(Perks.reset(p), isTrue);
      expect(p.gold, 50);
      expect(Perks.free(p), 4);
    });

    test('settings and perks survive a save', () {
      final s = freshState();
      s.player!.perks['treasure'] = 2;
      s.player!.useLbs = true;
      s.player!.textScale = 1.3;
      s.player!.highContrast = true;
      final back = AppState.fromJson(jsonDecode(jsonEncode(s.toJson())) as Map<String, dynamic>);
      expect(back.player!.perks['treasure'], 2);
      expect(back.player!.useLbs, isTrue);
      expect(back.player!.textScale, 1.3);
      expect(back.player!.highContrast, isTrue);
      expect(back.player!.soundCues, isTrue);
    });
  });

  group('Heart rate', () {
    test('parses the standard Bluetooth packet in 8-bit and 16-bit form', () {
      expect(HeartRate.parseMeasurement([0x00, 72]), 72);
      expect(HeartRate.parseMeasurement([0x01, 0x2C, 0x01]), isNull); // 300 bpm is implausible
      expect(HeartRate.parseMeasurement([0x01, 0x96, 0x00]), 150);
      expect(HeartRate.parseMeasurement([0x10, 61, 0x10, 0x03]), 61); // extra fields ignored
    });

    test('rejects empty, short and impossible packets', () {
      expect(HeartRate.parseMeasurement([]), isNull);
      expect(HeartRate.parseMeasurement([0x00]), isNull);
      expect(HeartRate.parseMeasurement([0x01, 0x70]), isNull);
      expect(HeartRate.parseMeasurement([0x00, 0]), isNull);
      expect(HeartRate.parseMeasurement([0x00, 255]), isNull);
    });

    test('zones follow the share of max heart rate', () {
      expect(HeartRate.zoneFor(100, 200), 1);
      expect(HeartRate.zoneFor(130, 200), 2);
      expect(HeartRate.zoneFor(150, 200), 3);
      expect(HeartRate.zoneFor(170, 200), 4);
      expect(HeartRate.zoneFor(190, 200), 5);
      expect(HeartRate.zoneFor(0, 200), 0);
      expect(HeartRate.estimateMaxHr(30), 190);
      expect(HeartRate.estimateMaxHr(5), 215);
      expect(HeartRate.estimateMaxHr(120), 120);
    });

    test('summaries need enough readings and report time in each zone', () {
      expect(HeartRate.summarize([100, 110], 190), isNull);
      final readings = [for (var i = 0; i < 20; i++) 100 + i * 5];
      final s = HeartRate.summarize(readings, 190)!;
      expect(s.min, 100);
      expect(s.max, 195);
      expect(s.avg, 148);
      expect(s.samples, 20);
      expect(s.secondsInZone.values.fold<int>(0, (a, b) => a + b), 20);
      expect(HeartRate.summarize([for (var i = 0; i < 12; i++) 400], 190), isNull);
    });

    test('sleep notes and formatting', () {
      expect(HeartRate.sleepNote(480), SleepNote.good);
      expect(HeartRate.sleepNote(390), SleepNote.okay);
      expect(HeartRate.sleepNote(300), SleepNote.short);
      expect(HeartRate.formatSleep(395), '6 h 35 min');
    });

    test('heart data and the paired sensor survive a save', () {
      final s = freshState();
      s.player!.maxHr = 180;
      s.player!.hrDeviceId = 'AA:BB';
      s.player!.hrDeviceName = 'My watch';
      s.dailyQuest!.avgHr = 120;
      s.dailyQuest!.maxHr = 160;
      final back = AppState.fromJson(jsonDecode(jsonEncode(s.toJson())) as Map<String, dynamic>);
      expect(back.player!.maxHr, 180);
      expect(back.player!.hrDeviceName, 'My watch');
      expect(back.dailyQuest!.avgHr, 120);
      expect(back.dailyQuest!.maxHr, 160);
    });
  });

  group('Abs and fat-burn library', () {
    test('every exercise has steps, a cue and a valid difficulty', () {
      for (final e in ExerciseCatalog.all) {
        expect(e.steps.length, greaterThanOrEqualTo(2), reason: e.id);
        expect(e.cue, isNotEmpty, reason: e.id);
        expect(e.difficulty, greaterThanOrEqualTo(1), reason: e.id);
        expect(e.difficulty, lessThanOrEqualTo(3), reason: e.id);
      }
    });

    test('ids are unique across the whole catalog', () {
      final seen = <String>{};
      for (final e in ExerciseCatalog.all) {
        expect(seen.add(e.id), isTrue, reason: 'duplicate ${e.id}');
      }
    });

    test('there are at least 100 ab, waist and fat-burn exercises', () {
      final n = ExerciseCatalog.all.where(BodyParts.isAbsOrFatBurn).length;
      expect(n, greaterThanOrEqualTo(100));
    });

    test('body parts are worked out sensibly', () {
      Set<BodyPart> of(String id) => BodyParts.of(ExerciseCatalog.byId(id));
      expect(of('crunch').contains(BodyPart.abs), isTrue);
      expect(of('russian_twist').contains(BodyPart.obliques), isTrue);
      expect(of('plank').contains(BodyPart.abs), isTrue);
      expect(of('push_up').contains(BodyPart.chest), isTrue);
      expect(of('pull_up').contains(BodyPart.back), isTrue);
      expect(of('jumping_jack').contains(BodyPart.cardio), isTrue);
      expect(of('bodyweight_squat').contains(BodyPart.legs), isTrue);
      expect(of('glute_bridge').contains(BodyPart.glutes), isTrue);
      expect(of('push_up').contains(BodyPart.legs), isFalse);
    });

    test('every exercise belongs to at least one body part', () {
      for (final e in ExerciseCatalog.all) {
        expect(BodyParts.of(e), isNotEmpty, reason: e.id);
      }
    });

    test('every body part filter has exercises', () {
      for (final part in BodyPart.values) {
        final n = ExerciseCatalog.all.where((e) => BodyParts.of(e).contains(part)).length;
        expect(n, greaterThan(0), reason: part.name);
      }
    });

    test('every gate lists real exercises', () {
      for (final program in Programs.all) {
        for (final id in program.exerciseIds) {
          ExerciseCatalog.byId(id);
        }
      }
    });

    test('the ab gates are enterable and use no gear the player lacks', () {
      final s = freshState();
      s.player!.level = 8;
      completeAll(s, s.dailyQuest!);
      for (final id in ['six_pack_starter', 'abs_shred', 'lower_abs_focus', 'obliques_waist', 'standing_abs']) {
        s.today.removeWhere((q) => q.kind == QuestKind.gate);
        final q = Engine.enterGate(s, day(0), id);
        expect(q, isNotNull, reason: id);
        expect(Engine.unusableExercises(s.player!, q!), isEmpty, reason: id);
        expect(q.tasks.length, greaterThanOrEqualTo(4), reason: id);
      }
    });

    test('the new ab and fat-burn plans ramp up', () {
      final abs = Plans.byId('abs28')!;
      expect(abs.sessions, 28);
      expect(abs.build(0).length, 4);
      final fat = Plans.byId('fatburn4')!;
      final a = fat.build(0)[1];
      final b = fat.build(11)[1];
      expect(b.target, greaterThan(a.target));
      expect(b.sets, greaterThanOrEqualTo(a.sets));
    });
  });
}
