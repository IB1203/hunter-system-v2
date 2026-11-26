import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme.dart';
import '../../state/app_controller.dart';

const _pages = <(IconData, String, String)>[
  (
    Icons.flag_rounded,
    'Your daily quest',
    'Every day the System gives you a quest sized to your level, goal and equipment. Finish it to earn XP, gold and keep your streak.',
  ),
  (
    Icons.shield_outlined,
    'Missing a day',
    'A missed quest costs a little XP and a curse until you clear a short penalty quest. Streak Shields, rest days and recovery days protect you. Your level is never lost.',
  ),
  (
    Icons.local_fire_department_outlined,
    'Bosses, gates and plans',
    'Every quest damages the weekly boss. Gates, your own routines and multi-week plans unlock after the daily quest for extra XP.',
  ),
  (
    Icons.fitness_center,
    'Your equipment',
    'Before each quest, tick the gear you have. Bought something new? Add it and your quests and exercise list will use it. Log weights to track records.',
  ),
  (
    Icons.auto_awesome,
    'Grow stronger',
    'Spend a skill point every level on permanent bonuses. Check History for your calendar, lifts and body progress. You can replay this guide in Profile.',
  ),
];

/// A short first-run guide. Marks itself as seen when closed.
Future<void> showTutorial(BuildContext context, WidgetRef ref) async {
  await showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => const _TutorialDialog(),
  );
  ref.read(appProvider.notifier).updatePlayer((p) => p.tutorialSeen = true);
}

class _TutorialDialog extends StatefulWidget {
  const _TutorialDialog();

  @override
  State<_TutorialDialog> createState() => _TutorialDialogState();
}

class _TutorialDialogState extends State<_TutorialDialog> {
  final _controller = PageController();
  int _page = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final last = _page == _pages.length - 1;
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(20),
      child: Container(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
        decoration: BoxDecoration(
          color: Hx.panel.withValues(alpha: 0.96),
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: Hx.glassEdge),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              height: 270,
              child: PageView.builder(
                controller: _controller,
                itemCount: _pages.length,
                onPageChanged: (i) => setState(() => _page = i),
                itemBuilder: (context, i) {
                  final (icon, title, body) = _pages[i];
                  return Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 76,
                        height: 76,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Hx.mana.withValues(alpha: 0.18),
                          border: Border.all(color: Hx.mana.withValues(alpha: 0.6)),
                        ),
                        child: Icon(icon, size: 36, color: Hx.mana),
                      ),
                      const SizedBox(height: 18),
                      Text(title, style: text.headlineSmall, textAlign: TextAlign.center),
                      const SizedBox(height: 10),
                      Text(body,
                          textAlign: TextAlign.center,
                          style: text.bodyMedium!.copyWith(color: Hx.textDim, height: 1.45)),
                    ],
                  );
                },
              ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < _pages.length; i++)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: i == _page ? 20 : 7,
                    height: 7,
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(4),
                      color: i == _page ? Hx.mana : Colors.white.withValues(alpha: 0.25),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Skip'),
                ),
                const Spacer(),
                FilledButton(
                  onPressed: () {
                    if (last) {
                      Navigator.of(context).pop();
                    } else {
                      _controller.nextPage(
                        duration: const Duration(milliseconds: 300),
                        curve: Curves.easeOut,
                      );
                    }
                  },
                  child: Text(last ? 'Let\'s go' : 'Next'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
