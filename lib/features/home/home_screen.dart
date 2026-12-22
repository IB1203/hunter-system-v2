import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/game_rules.dart';
import '../../core/motion.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../domain/engine.dart';
import '../../domain/extras.dart';
import '../../domain/exercise_catalog.dart';
import '../../domain/models.dart';
import '../../domain/programs.dart';
import '../../state/app_controller.dart';
import '../../domain/heart.dart';
import '../../state/health_service.dart';
import '../boss/boss_card.dart';
import '../gates/gates_screen.dart';
import '../history/history_screen.dart';
import '../plans/plans_screen.dart';
import '../routines/routines_screen.dart';
import '../skills/skills_screen.dart';
import '../inbox/inbox_screen.dart';
import '../quests/quest_card.dart';
import '../quests/quest_sheets.dart';
import '../shop/shop_screen.dart';

void _push(BuildContext context, Widget screen) {
  Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));
}

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  String _greeting() {
    final h = DateTime.now().hour;
    if (h < 5) return 'Up late';
    if (h < 12) return 'Good morning';
    if (h < 18) return 'Good afternoon';
    return 'Good evening';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(appProvider);
    final player = state.player!;
    final steps = ref.watch(healthStepsProvider);
    final watch = ref.watch(watchSnapshotProvider);
    final text = Theme.of(context).textTheme;
    final today = todayKey();
    final week = Engine.weekStats(state, today);
    final readiness = state.readiness;

    // Everything that is not the main quest, urgent ones first.
    final extras = state.today.where((q) => q.isExtra).toList()
      ..sort((a, b) => _urgency(a).compareTo(_urgency(b)));

    var step = 0;
    Widget stagger(Widget child) =>
        FadeSlideIn(delay: Duration(milliseconds: 70 * step++), child: child);

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
        children: [
          stagger(
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Hi, ${player.name}', style: text.headlineMedium),
                      Text(
                        '${_greeting()}. ${Engine.titleFor(player)}',
                        style: text.bodySmall!.copyWith(color: Hx.textDim),
                      ),
                    ],
                  ),
                ),
                _BellButton(unread: state.unreadAlerts),
                const SizedBox(width: 10),
                _Avatar(
                  name: player.name,
                  color: RankEmblem.colorFor(player.rank.letter),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          stagger(
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _RoundIconButton(
                    icon: Icons.add,
                    label: 'Enter a gate',
                    onTap: () => _push(context, const GatesScreen()),
                  ),
                  const SizedBox(width: 8),
                  const _Pill(label: 'Today', selected: true),
                  const SizedBox(width: 8),
                  _Pill(label: 'Quests', onTap: () => ref.read(tabProvider.notifier).go(1)),
                  const SizedBox(width: 8),
                  _Pill(label: 'Gates', onTap: () => _push(context, const GatesScreen())),
                  const SizedBox(width: 8),
                  _Pill(label: 'Armory', onTap: () => _push(context, const ShopScreen())),
                  const SizedBox(width: 8),
                  _Pill(label: 'Inbox', onTap: () => _push(context, const InboxScreen())),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          stagger(_StatusWindow(player: player)),
          const SizedBox(height: 12),
          stagger(_Resources(player: player)),
          if (player.healthSync && steps != null) ...[
            const SizedBox(height: 8),
            stagger(_StepsCard(steps: steps, player: player)),
          ],
          if (watch != null && player.healthSync) ...[
            const SizedBox(height: 8),
            stagger(_WatchCard(snapshot: watch, hasCheckIn: readiness != null)),
          ],
          const SizedBox(height: 8),
          stagger(_WaterCard(ml: Extras.waterToday(state, today), goal: player.waterGoalMl)),
          if (player.cursed) ...[
            const SizedBox(height: 12),
            stagger(_CurseBanner(hasQuest: state.penaltyQuest != null)),
          ],
          const SizedBox(height: 18),
          stagger(_systemMessage(state, today)),
          const SizedBox(height: 10),
          for (final q in [
            if (state.dailyQuest != null) state.dailyQuest!,
            ...extras,
          ])
            stagger(
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: QuestCard(quest: q, prominent: !q.isExtra),
              ),
            ),
          if (state.boss != null) stagger(BossCard(boss: state.boss!)),
          const SectionHeading('Last 7 days'),
          stagger(
            Row(
              children: [
                Expanded(child: _Figure(value: week.quests, label: 'Quests')),
                const SizedBox(width: 10),
                Expanded(child: _Figure(value: week.minutes, label: 'Active min')),
                const SizedBox(width: 10),
                Expanded(child: _Figure(value: week.xp, label: 'XP earned')),
              ],
            ),
          ),
          const SectionHeading('Quick access'),
          stagger(
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _Tile(
                    icon: Icons.door_front_door_outlined,
                    title: 'Gates',
                    subtitle: '${Programs.all.length} home workouts',
                    on: state.dailyQuest != null &&
                        state.dailyQuest!.status != QuestStatus.pending,
                    onTap: () => _push(context, const GatesScreen()),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _Tile(
                    style: _TileStyle.cream,
                    icon: Icons.toll,
                    title: 'Armory',
                    subtitle: '${player.gold} gold',
                    on: player.shields > 0,
                    onTap: () => _push(context, const ShopScreen()),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          stagger(
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _Tile(
                    style: _TileStyle.peach,
                    icon: Icons.monitor_heart_outlined,
                    title: 'Check-in',
                    subtitle: readiness == null
                        ? 'How do you feel?'
                        : 'Readiness: ${readiness.statusLabel.toLowerCase()}',
                    on: readiness != null,
                    onTap: () => showReadinessSheet(context),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Engine.canTakeRestDay(state, today)
                      ? _Tile(
                          icon: Icons.self_improvement,
                          title: 'Rest day',
                          subtitle: 'Once a week, streak kept',
                          on: false,
                          onTap: () => _confirmRest(context, ref),
                        )
                      : _Tile(
                          icon: Icons.menu_book_outlined,
                          title: 'Exercises',
                          subtitle: '${ExerciseCatalog.all.length} with demos',
                          on: false,
                          onTap: () => ref.read(tabProvider.notifier).go(2),
                        ),
                ),
              ],
            ),
          ),
          const SectionHeading('Train and track'),
          stagger(
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _Tile(
                    icon: Icons.insights,
                    title: 'History',
                    subtitle: 'Calendar, lifts, body',
                    on: false,
                    onTap: () => _push(context, const HistoryScreen()),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _Tile(
                    style: _TileStyle.cream,
                    icon: Icons.edit_note,
                    title: 'My routines',
                    subtitle: state.routines.isEmpty
                        ? 'Build your own workout'
                        : '${state.routines.length} saved',
                    on: state.routines.isNotEmpty,
                    onTap: () => _push(context, const RoutinesScreen()),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          stagger(
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _Tile(
                    style: _TileStyle.peach,
                    icon: Icons.event_note,
                    title: 'Plans',
                    subtitle: Extras.activePlan(state)?.name ?? 'Multi-week goals',
                    on: Extras.activePlan(state) != null,
                    onTap: () => _push(context, const PlansScreen()),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _Tile(
                    icon: Icons.auto_awesome,
                    title: 'Skills',
                    subtitle: Perks.free(player) > 0
                        ? '${Perks.free(player)} points to spend'
                        : 'Permanent bonuses',
                    on: Perks.free(player) > 0,
                    onTap: () => _push(context, const SkillsScreen()),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Lower sorts first: things with a clock or a cost come before the rest.
  int _urgency(Quest q) {
    if (q.kind == QuestKind.emergency) return 0;
    if (q.kind == QuestKind.penalty) return 1;
    if (q.status == QuestStatus.pending) return 2;
    return 3;
  }

  Widget _systemMessage(AppState state, String today) {
    final player = state.player!;
    final daily = state.dailyQuest;
    final emergency = state.emergencyQuest;
    if (player.restDayKey == today) {
      return const SystemLine('Rest day. Your streak is protected', color: Hx.vital);
    }
    if (state.readiness?.pain ?? false) {
      return const SystemLine('Rest advised. Your streak is protected today', color: Hx.alert);
    }
    if (emergency != null && emergency.status == QuestStatus.pending) {
      return const SystemLine('EMERGENCY QUEST. The clock is running', color: Hx.alert);
    }
    if (player.cursed) {
      return const SystemLine('You are cursed. Clear the penalty quest', color: Hx.alert);
    }
    if (daily != null && daily.status == QuestStatus.completed) {
      return const SystemLine('Daily quest complete. Recover well', color: Hx.vital);
    }
    if (Engine.streakAtRisk(state, today)) {
      return SystemLine(
        'Your ${player.streak}-day streak is at risk. Today\'s quest saves it',
        color: Hx.violet,
      );
    }
    if (daily != null && daily.kind == QuestKind.comeback) {
      return const SystemLine('Welcome back, hunter. Nothing was lost', color: Hx.violet);
    }
    if (daily != null && daily.isRecovery) {
      return const SystemLine('Recovery is scheduled for today', color: Hx.vital);
    }
    if (daily != null && daily.started) {
      return const SystemLine('Quest in progress');
    }
    return const SystemLine('A daily quest has arrived');
  }
}

class _BellButton extends StatelessWidget {
  const _BellButton({required this.unread});

  final int unread;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: unread == 0 ? 'System messages' : '$unread unread System messages',
      child: GestureDetector(
        onTap: () => _push(context, const InboxScreen()),
        child: Pressable(
          onTap: () {},
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: unread > 0 ? Hx.mana : Hx.glassEdge),
                ),
                child: Icon(
                  unread > 0 ? Icons.notifications_active : Icons.notifications_none,
                  color: unread > 0 ? Hx.mana : Hx.textDim,
                ),
              ),
              if (unread > 0)
                Positioned(
                  right: -4,
                  top: -4,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                    decoration: BoxDecoration(
                      color: Hx.alert,
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Text(
                      unread > 9 ? '9+' : '$unread',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: Hx.abyss,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Gold, shields and boosts at a glance.
class _Resources extends StatelessWidget {
  const _Resources({required this.player});

  final Player player;

  @override
  Widget build(BuildContext context) {
    Widget chip(IconData icon, Color color, String label, int value) => Expanded(
          child: SystemPanel(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            onTap: () => _push(context, const ShopScreen()),
            child: Row(
              children: [
                Icon(icon, color: color, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      CountUp(
                        value: value,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      Text(
                        label,
                        style: Theme.of(context)
                            .textTheme
                            .labelSmall!
                            .copyWith(color: Hx.textDim),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
    return Row(
      children: [
        chip(Icons.toll, Hx.gold, 'Gold', player.gold),
        const SizedBox(width: 8),
        chip(Icons.shield_outlined, Hx.mana, 'Shields', player.shields),
        const SizedBox(width: 8),
        chip(Icons.bolt, Hx.violet, 'Boosts', player.boosts),
      ],
    );
  }
}

/// Today's steps from the phone's health data, and the gold they pay.
class _StepsCard extends StatelessWidget {
  const _StepsCard({required this.steps, required this.player});

  final int steps;
  final Player player;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final cap = GameRules.stepsPerGold * GameRules.maxStepGoldPerDay;
    final claimed = player.stepGoldKey == todayKey() ? player.stepGoldClaimed : 0;
    return SystemPanel(
      accent: Hx.vital,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.directions_walk, color: Hx.vital, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: CountUp(
                  value: steps,
                  suffix: ' steps today',
                  style: text.titleMedium,
                ),
              ),
              Tag('$claimed / ${GameRules.maxStepGoldPerDay} gold', color: Hx.gold, icon: Icons.toll),
            ],
          ),
          const SizedBox(height: 10),
          XpBar(progress: steps / cap, color: Hx.vital, height: 6),
          const SizedBox(height: 6),
          Text(
            '1 gold per ${GameRules.stepsPerGold} steps, up to ${GameRules.maxStepGoldPerDay} a day.',
            style: text.bodySmall!.copyWith(color: Hx.textDim),
          ),
        ],
      ),
    );
  }
}

class _CurseBanner extends StatelessWidget {
  const _CurseBanner({required this.hasQuest});

  final bool hasQuest;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final cut = ((1 - GameRules.curseXpMultiplier) * 100).round();
    return PulseGlow(
      color: Hx.alert,
      radius: 16,
      child: SystemPanel(
        accent: Hx.alert,
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            const Icon(Icons.warning_amber_rounded, color: Hx.alert),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Cursed: -$cut% XP', style: text.titleSmall!.copyWith(color: Hx.alert)),
                  const SizedBox(height: 2),
                  Text(
                    hasQuest
                        ? 'Finish today\'s penalty quest to lift it. Your level is safe.'
                        : 'A penalty quest will arrive with the next day. Your level is safe.',
                    style: text.bodySmall!.copyWith(color: Hx.textDim, height: 1.35),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The player's status window: rank, level, XP and streak in one glance.
class _StatusWindow extends StatelessWidget {
  const _StatusWindow({required this.player});

  final Player player;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final rank = player.rank;
    final next = GameRules.nextRank(player.level);
    final color = RankEmblem.colorFor(rank.letter);

    return SystemPanel(
      accent: color,
      glow: true,
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 14),
      child: Column(
        children: [
          Row(
            children: [
              PulseGlow(
                color: color,
                radius: 30,
                child: RankEmblem(letter: rank.letter, size: 92, variant: player.emblem),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CountUp(
                      value: player.level,
                      prefix: 'Level ',
                      style: text.displaySmall,
                    ),
                    Text(
                      'Rank ${rank.letter}, ${rank.title.toLowerCase()}',
                      style: text.titleSmall!.copyWith(color: color),
                    ),
                    const SizedBox(height: 10),
                    XpBar(progress: player.levelProgress),
                    const SizedBox(height: 5),
                    Text(
                      '${player.xp} / ${player.xpToNext} XP to level ${player.level + 1}',
                      style: text.bodySmall!.copyWith(color: Hx.textDim),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Divider(),
          const SizedBox(height: 10),
          Row(
            children: [
              _mini(context, player.streak, 'Day streak'),
              _mini(context, player.questsCompleted, 'Quests done'),
              _mini(
                context,
                null,
                next == null ? 'Top rank' : 'Rank ${next.letter} at',
                text: next == null ? 'Max' : 'Lv ${next.minLevel}',
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _mini(BuildContext context, int? value, String label, {String? text}) {
    final t = Theme.of(context).textTheme;
    return Expanded(
      child: Column(
        children: [
          if (value != null)
            CountUp(value: value, style: t.headlineSmall)
          else
            Text(text ?? '', style: t.headlineSmall),
          Text(label, style: t.bodySmall!.copyWith(color: Hx.textDim)),
        ],
      ),
    );
  }
}

class _Figure extends StatelessWidget {
  const _Figure({required this.value, required this.label});

  final int value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return SystemPanel(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      child: Column(
        children: [
          CountUp(value: value, style: text.headlineMedium),
          Text(label, style: text.bodySmall!.copyWith(color: Hx.textDim)),
        ],
      ),
    );
  }
}

Future<void> _confirmRest(BuildContext context, WidgetRef ref) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Take a rest day?'),
      content: const Text(
        'Today\'s quest is skipped without any penalty and your streak is '
        'protected. You can do this once a week.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: const Text('Not now'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: const Text('Rest today'),
        ),
      ],
    ),
  );
  if (ok == true) ref.read(appProvider.notifier).takeRestDay();
}

const _ink = Color(0xFF2A140A);
const _inkDim = Color(0xFF7A5C4B);

/// A rounded pill tab: cream when selected, frosted glass otherwise.
class _Pill extends StatelessWidget {
  const _Pill({required this.label, this.selected = false, this.onTap});

  final String label;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: onTap != null,
      selected: selected,
      label: label,
      child: Pressable(
        onTap: onTap,
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 11),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(30),
              color: selected ? const Color(0xFFFFF1E4) : Colors.white.withValues(alpha: 0.10),
              border: Border.all(color: selected ? Colors.transparent : Hx.glassEdge),
            ),
            child: Text(
              label,
              style: Theme.of(context).textTheme.titleSmall!.copyWith(
                    color: selected ? _ink : Hx.text,
                    fontWeight: FontWeight.w700,
                  ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RoundIconButton extends StatelessWidget {
  const _RoundIconButton({required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: Pressable(
        onTap: onTap,
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withValues(alpha: 0.10),
              border: Border.all(color: Hx.glassEdge),
            ),
            child: Icon(icon, color: Hx.text, size: 22),
          ),
        ),
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.name, required this.color});

  final String name;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final letter = name.trim().isEmpty ? '?' : name.trim()[0].toUpperCase();
    return Semantics(
      label: 'Profile picture for $name',
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [color, color.withValues(alpha: 0.55)],
          ),
          border: Border.all(color: Colors.white.withValues(alpha: 0.7), width: 1.5),
        ),
        alignment: Alignment.center,
        child: Text(
          letter,
          style: Theme.of(context)
              .textTheme
              .titleMedium!
              .copyWith(color: _ink, fontWeight: FontWeight.w800),
        ),
      ),
    );
  }
}

enum _TileStyle { glass, cream, peach }

/// A rounded square tile, like the smart-home cards: an icon, a small
/// on/off switch, a title and one line of detail.
class _Tile extends StatelessWidget {
  const _Tile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.on = false,
    this.style = _TileStyle.glass,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool on;
  final _TileStyle style;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final light = style != _TileStyle.glass;
    final fg = light ? _ink : Hx.text;
    final dim = light ? _inkDim : Hx.textDim;

    final content = SizedBox(
      height: 132,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: light ? Colors.white.withValues(alpha: 0.55) : Colors.white.withValues(alpha: 0.14),
                ),
                child: Icon(icon, size: 20, color: fg),
              ),
              const Spacer(),
              _MiniToggle(on: on),
            ],
          ),
          const Spacer(),
          Text(title, style: text.titleMedium!.copyWith(color: fg, fontWeight: FontWeight.w700)),
          const SizedBox(height: 2),
          Text(
            subtitle,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: text.bodySmall!.copyWith(color: dim),
          ),
        ],
      ),
    );

    if (!light) {
      return SystemPanel(
        padding: const EdgeInsets.all(16),
        onTap: onTap,
        child: content,
      );
    }
    final colors = style == _TileStyle.cream
        ? const [Color(0xFFFFF6EE), Color(0xFFFFE7D6)]
        : const [Color(0xFFF0BFA6), Color(0xFFD08566)];
    return Pressable(
      onTap: onTap,
      child: Semantics(
        button: true,
        label: '$title. $subtitle',
        child: Material(
          type: MaterialType.transparency,
          child: Ink(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(26),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: colors,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.22),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(26),
              onTap: onTap,
              child: Padding(padding: const EdgeInsets.all(16), child: content),
            ),
          ),
        ),
      ),
    );
  }
}

/// A small switch-shaped indicator (orange when on).
class _MiniToggle extends StatelessWidget {
  const _MiniToggle({required this.on});

  final bool on;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        width: 44,
        height: 26,
        padding: const EdgeInsets.all(3),
        alignment: on ? Alignment.centerRight : Alignment.centerLeft,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(13),
          color: on ? const Color(0xFFFF7A3D) : Colors.black.withValues(alpha: 0.25),
        ),
        child: Container(
          width: 20,
          height: 20,
          decoration: const BoxDecoration(shape: BoxShape.circle, color: Colors.white),
        ),
      ),
    );
  }
}

/// Today's water, with quick add buttons. Reaching the goal pays a little gold.
class _WaterCard extends ConsumerWidget {
  const _WaterCard({required this.ml, required this.goal});

  final int ml;
  final int goal;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final controller = ref.read(appProvider.notifier);
    return SystemPanel(
      accent: ml >= goal ? Hx.vital : Hx.line,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.water_drop_outlined, color: Color(0xFF8CCBFF), size: 20),
              const SizedBox(width: 10),
              Expanded(child: Text('Water', style: text.titleMedium)),
              Text('$ml / $goal ml', style: text.titleSmall!.copyWith(color: Hx.textDim)),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: ml <= 0 ? null : () => controller.addWater(-250),
                  style: OutlinedButton.styleFrom(minimumSize: const Size(0, 40)),
                  child: const Text('-250'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton.tonal(
                  onPressed: () => controller.addWater(250),
                  style: FilledButton.styleFrom(minimumSize: const Size(0, 40)),
                  child: const Text('+250'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton.tonal(
                  onPressed: () => controller.addWater(500),
                  style: FilledButton.styleFrom(minimumSize: const Size(0, 40)),
                  child: const Text('+500'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          XpBar(progress: goal == 0 ? 0 : ml / goal, color: const Color(0xFF8CCBFF), height: 6),
          const SizedBox(height: 4),
          Text(
            ml >= goal
                ? 'Goal reached. Nice.'
                : '+${Extras.waterGold} gold when you reach your daily goal.',
            style: text.bodySmall!.copyWith(color: Hx.textDim),
          ),
        ],
      ),
    );
  }
}

/// Last night's sleep and resting heart rate from the watch, with a nudge to
/// check in after a short night.
class _WatchCard extends StatelessWidget {
  const _WatchCard({required this.snapshot, required this.hasCheckIn});

  final WatchSnapshot snapshot;
  final bool hasCheckIn;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final sleep = snapshot.sleepMinutes;
    final note = sleep == null ? null : HeartRate.sleepNote(sleep);
    return SystemPanel(
      accent: note == SleepNote.short ? Hx.alert : Hx.line,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      onTap: note == SleepNote.short && !hasCheckIn ? () => showReadinessSheet(context) : null,
      child: Row(
        children: [
          const Icon(Icons.watch_outlined, color: Hx.mana),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('From your watch', style: text.titleSmall),
                Text(
                  [
                    if (sleep != null) 'Slept ${HeartRate.formatSleep(sleep)}',
                    if (snapshot.restingHr != null) 'Resting ${snapshot.restingHr} bpm',
                  ].join('  |  '),
                  style: text.bodySmall!.copyWith(color: Hx.textDim),
                ),
                if (note == SleepNote.short && !hasCheckIn)
                  Text(
                    'Short night. Tap to check in so the System can lighten today.',
                    style: text.bodySmall!.copyWith(color: Hx.alert),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
