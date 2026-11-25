import '../core/game_rules.dart';
import 'engine.dart';
import 'models.dart';

/// One notification the phone should show at a set time.
class PlannedNotification {
  const PlannedNotification({
    required this.id,
    required this.at,
    required this.title,
    required this.body,
    this.channel = 'quests',
  });

  final int id;
  final DateTime at;
  final String title;
  final String body;
  final String channel;
}

/// Works out which notifications to schedule for the next week.
///
/// Pure Dart: it reads the save and returns a list, so it is easy to test.
/// The phone-side service cancels everything and schedules this list again
/// after every change, which keeps the notifications in step with the quests
/// (finish today's quest and today's reminders disappear).
class NotificationPlanner {
  const NotificationPlanner._();

  static const int horizonDays = 7;

  static const List<String> _reminderLines = [
    'Your quest is waiting. A few minutes is enough.',
    'The System is watching. Answer the call.',
    'Small effort today, big rank tomorrow.',
    'Your gate will not stay open forever.',
    'Show up for 10 minutes. The XP pays for itself.',
  ];

  static List<PlannedNotification> plan(AppState s, DateTime now) {
    final p = s.player;
    if (p == null || !p.notifications) return const [];
    final out = <PlannedNotification>[];
    var n = 0;
    void add(DateTime at, String title, String body, {String channel = 'quests'}) {
      if (!at.isAfter(now)) return;
      out.add(PlannedNotification(
        id: 1000 + n++,
        at: at,
        title: title,
        body: body,
        channel: channel,
      ));
    }

    final today = DateTime(now.year, now.month, now.day);
    final dailyDone = s.dailyQuest != null && s.dailyQuest!.status != QuestStatus.pending;
    final resting = s.readiness?.pain ?? false;

    for (var i = 0; i < horizonDays; i++) {
      final day = today.add(Duration(days: i));
      final key = dateKey(day);
      final skipQuestReminders = (i == 0 && (dailyDone || resting)) || p.restDayKey == key;

      // Daily reminder.
      if (!skipQuestReminders) {
        final line = _reminderLines[stableHash(key) % _reminderLines.length];
        add(
          DateTime(day.year, day.month, day.day, p.reminderHour),
          i == 0 && s.dailyQuest != null
              ? '[ ${s.dailyQuest!.title} ]'
              : '[ A new quest awaits ]',
          line,
        );
      }

      // Last-call warning for the evening, when there is a streak to lose.
      if (!skipQuestReminders && p.streak > 0) {
        add(
          DateTime(day.year, day.month, day.day, 21),
          '[ Streak at risk ]',
          'Your ${p.streak}-day streak needs a quest before midnight.',
        );
      }

      // Emergency quests are planned from the date, so we can announce them.
      final plan = Engine.emergencyPlan(p, key);
      if (plan != null && !resting && p.restDayKey != key) {
        add(
          DateTime(day.year, day.month, day.day, plan.hour, plan.minute),
          '[ EMERGENCY QUEST ]',
          'A gate has breached. You have ${GameRules.emergencyWindowMinutes ~/ 60} '
              'hours to respond for bonus XP and gold.',
          channel: 'emergency',
        );
      }
    }

    // Weekly boss: warn on the last evening.
    final boss = s.boss;
    if (boss != null && !boss.defeated) {
      final monday = parseDateKey(boss.weekKey);
      final sunday = DateTime(monday.year, monday.month, monday.day + 6, 18);
      add(
        sunday,
        '[ ${boss.name} is escaping ]',
        '${boss.hp} HP left. Finish a quest tonight to deal damage.',
        channel: 'boss',
      );
    }

    // A curse is waiting for a Penalty Quest.
    if (p.cursed) {
      add(
        DateTime(today.year, today.month, today.day + 1, 8),
        '[ Penalty quest active ]',
        'Clear it to lift the curse and get your full XP back.',
        channel: 'penalty',
      );
    }

    // Come-back nudge after a quiet spell.
    final last = p.lastActiveKey;
    if (last != null && last.isNotEmpty) {
      final lastDay = parseDateKey(last);
      add(
        DateTime(lastDay.year, lastDay.month, lastDay.day + 3, 10),
        '[ The gate is still open ]',
        'You have been away for 3 days. Nothing is lost. Come back with a light quest.',
      );
    }

    out.sort((a, b) => a.at.compareTo(b.at));
    // Android and iOS cap pending notifications; keep the soonest ones.
    return out.length > 60 ? out.sublist(0, 60) : out;
  }
}
