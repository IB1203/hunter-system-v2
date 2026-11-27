import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/motion.dart';
import 'core/theme.dart';
import 'core/widgets.dart';
import 'domain/models.dart';
import 'features/home/home_screen.dart';
import 'features/inbox/inbox_screen.dart';
import 'features/library/library_screen.dart';
import 'features/onboarding/onboarding_screen.dart';
import 'features/profile/profile_screen.dart';
import 'features/tutorial/tutorial_dialog.dart';
import 'features/progress/progress_screen.dart';
import 'features/quests/quests_screen.dart';
import 'state/app_controller.dart';

class HunterApp extends StatelessWidget {
  const HunterApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Hunter System',
      debugShowCheckedModeBanner: false,
      theme: buildHunterTheme(),
      builder: (context, child) => Consumer(
        builder: (context, ref, _) {
          final on = ref.watch(appProvider.select((s) => s.player?.animations ?? true));
          final scale = ref.watch(appProvider.select((s) => s.player?.textScale ?? 1.0));
          final contrast = ref.watch(appProvider.select((s) => s.player?.highContrast ?? false));
          final drift = ref.watch(appProvider.select((s) => s.player?.animatedBackdrop ?? false));
          return MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
            child: A11yScope(
              highContrast: contrast,
              child: MotionScope(
                enabled: on,
                child: AuroraBackground(animated: drift, child: child ?? const SizedBox.shrink()),
              ),
            ),
          );
        },
      ),
      home: const _Root(),
    );
  }
}

class _Root extends ConsumerStatefulWidget {
  const _Root();

  @override
  ConsumerState<_Root> createState() => _RootState();
}

class _RootState extends ConsumerState<_Root> with WidgetsBindingObserver {
  Timer? _clock;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Emergency quests open and expire by the clock, so check every half minute.
    _clock = Timer.periodic(const Duration(seconds: 30), (_) {
      ref.read(appProvider.notifier).tick();
    });
  }

  @override
  void dispose() {
    _clock?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // A new day may have started while the app was in the background.
    if (state == AppLifecycleState.resumed) {
      ref.read(appProvider.notifier).tick();
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.detached) {
      // Saves are batched, so write anything pending before the app sleeps.
      ref.read(appProvider.notifier).flushSave();
    }
  }

  @override
  Widget build(BuildContext context) {
    final loaded = ref.watch(appProvider.select((s) => s.loaded));
    final hasPlayer = ref.watch(appProvider.select((s) => s.player != null));
    if (!loaded) {
      return const Scaffold(
        body: Center(child: SystemLine('Loading', center: true)),
      );
    }
    if (!hasPlayer) return const OnboardingScreen();
    return const _Shell();
  }
}

class _Shell extends ConsumerStatefulWidget {
  const _Shell();

  @override
  ConsumerState<_Shell> createState() => _ShellState();
}

class _ShellState extends ConsumerState<_Shell> with SingleTickerProviderStateMixin {
  late final AnimationController _fade =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 320))
        ..value = 1;

  @override
  void initState() {
    super.initState();
    // First launch: a short guide, shown once.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final seen = ref.read(appProvider).player?.tutorialSeen ?? true;
      if (!seen) showTutorial(context, ref);
    });
  }

  @override
  void dispose() {
    _fade.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<int>(tabProvider, (_, __) {
      if (MotionScope.of(context)) _fade.forward(from: 0);
    });
    final tab = ref.watch(tabProvider);
    final urgent = ref.watch(appProvider.select((s) => s.today.any((q) =>
        q.status == QuestStatus.pending &&
        (q.kind == QuestKind.emergency || q.kind == QuestKind.penalty))));

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: _BannerHost(
        child: FadeTransition(
          opacity: CurvedAnimation(parent: _fade, curve: Curves.easeOut),
          child: _LazyIndexedStack(
            index: tab,
            builders: const [
              HomeScreen.new,
              QuestsScreen.new,
              LibraryScreen.new,
              ProgressScreen.new,
              ProfileScreen.new,
            ],
          ),
        ),
      ),
      bottomNavigationBar: _HunterNavBar(
        index: tab,
        urgentQuests: urgent,
        onSelected: (i) => ref.read(tabProvider.notifier).go(i),
      ),
    );
  }
}

/// Like IndexedStack, but a tab is only built the first time it is opened, so
/// the app starts faster and hidden tabs do not do work.
class _LazyIndexedStack extends StatefulWidget {
  const _LazyIndexedStack({required this.index, required this.builders});

  final int index;
  final List<Widget Function()> builders;

  @override
  State<_LazyIndexedStack> createState() => _LazyIndexedStackState();
}

class _LazyIndexedStackState extends State<_LazyIndexedStack> {
  late final List<bool> _built = List<bool>.filled(widget.builders.length, false);

  @override
  Widget build(BuildContext context) {
    _built[widget.index] = true;
    return IndexedStack(
      index: widget.index,
      children: [
        for (var i = 0; i < widget.builders.length; i++)
          _built[i] ? widget.builders[i]() : const SizedBox.shrink(),
      ],
    );
  }
}

class _NavItem {
  const _NavItem(this.icon, this.activeIcon, this.label);
  final IconData icon;
  final IconData activeIcon;
  final String label;
}

class _HunterNavBar extends StatelessWidget {
  const _HunterNavBar({
    required this.index,
    required this.onSelected,
    required this.urgentQuests,
  });

  final int index;
  final ValueChanged<int> onSelected;
  final bool urgentQuests;

  static const _items = [
    _NavItem(Icons.home_outlined, Icons.home_rounded, 'Status'),
    _NavItem(Icons.flag_outlined, Icons.flag_rounded, 'Quests'),
    _NavItem(Icons.fitness_center, Icons.fitness_center, 'Exercises'),
    _NavItem(Icons.insights, Icons.insights, 'Progress'),
    _NavItem(Icons.person_outline, Icons.person_rounded, 'Profile'),
  ];

  @override
  Widget build(BuildContext context) {
    final animate = MotionScope.of(context);
    const radius = BorderRadius.all(Radius.circular(34));
    final pill = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            const Color(0xFFFFEFE2).withValues(alpha: 0.20),
            const Color(0xFFFFE0CC).withValues(alpha: 0.08),
          ],
        ),
        border: Border.all(color: Hx.glassEdge),
      ),
      child: SizedBox(
        height: 68,
        child: Row(
          children: [
            for (var i = 0; i < _items.length; i++)
              Expanded(
                child: Semantics(
                  button: true,
                  selected: i == index,
                  label: _items[i].label,
                  child: InkResponse(
                    onTap: () => onSelected(i),
                    radius: 34,
                    child: Center(
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          AnimatedContainer(
                            duration:
                                animate ? const Duration(milliseconds: 280) : Duration.zero,
                            curve: Curves.easeOutBack,
                            width: i == index ? 50 : 40,
                            height: i == index ? 50 : 40,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: i == index
                                  ? const Color(0xFFFFF1E4)
                                  : Colors.transparent,
                              boxShadow: i == index
                                  ? [
                                      BoxShadow(
                                        color: Hx.mana.withValues(alpha: 0.55),
                                        blurRadius: 18,
                                        spreadRadius: 1,
                                      ),
                                    ]
                                  : const [],
                            ),
                            child: Icon(
                              i == index ? _items[i].activeIcon : _items[i].icon,
                              size: 24,
                              color: i == index ? const Color(0xFF2A140A) : Hx.textDim,
                            ),
                          ),
                          if (i == 1 && urgentQuests)
                            Positioned(
                              right: 2,
                              top: 2,
                              child: Container(
                                width: 10,
                                height: 10,
                                decoration: BoxDecoration(
                                  color: Hx.alert,
                                  shape: BoxShape.circle,
                                  border: Border.all(color: Hx.abyss, width: 1.5),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
        child: RepaintBoundary(
          child: ClipRRect(borderRadius: radius, child: pill),
        ),
      ),
    );
  }
}

/// Slides System alerts in over the app. Only alerts marked as banners
/// (penalties, emergencies) interrupt; the rest wait quietly in the inbox.
class _BannerHost extends ConsumerStatefulWidget {
  const _BannerHost({required this.child});

  final Widget child;

  @override
  ConsumerState<_BannerHost> createState() => _BannerHostState();
}

class _BannerHostState extends ConsumerState<_BannerHost> {
  int _lastId = 0;
  SystemAlert? _current;
  Timer? _hide;

  @override
  void initState() {
    super.initState();
    // Alerts raised while the app was opening (a penalty, an emergency) should
    // still greet the player, as long as they are fresh.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final fresh = _freshBanners(0);
      final alerts = ref.read(appProvider).alerts;
      _lastId = alerts.isEmpty ? 0 : alerts.first.id;
      if (fresh.isNotEmpty) _show(fresh.first);
    });
  }

  List<SystemAlert> _freshBanners(int afterId) {
    final now = DateTime.now();
    return ref.read(appProvider).alerts.where((a) {
      if (a.id <= afterId || !a.banner || a.read) return false;
      final t = DateTime.tryParse(a.at);
      return t != null && now.difference(t).inSeconds.abs() < 90;
    }).toList();
  }

  void _show(SystemAlert alert) {
    _hide?.cancel();
    setState(() => _current = alert);
    _hide = Timer(const Duration(seconds: 5), _dismiss);
  }

  void _dismiss() {
    if (mounted) setState(() => _current = null);
  }

  @override
  void dispose() {
    _hide?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<int>(
      appProvider.select((s) => s.alerts.isEmpty ? 0 : s.alerts.first.id),
      (prev, next) {
        if (next <= _lastId) return;
        final fresh = _freshBanners(_lastId);
        _lastId = next;
        if (fresh.isNotEmpty) _show(fresh.first);
      },
    );
    final alert = _current;
    final animate = MotionScope.of(context);
    return Stack(
      children: [
        widget.child,
        Positioned(
          left: 12,
          right: 12,
          top: 0,
          child: SafeArea(
            bottom: false,
            child: AnimatedSlide(
              offset: alert == null ? const Offset(0, -1.4) : Offset.zero,
              duration: animate ? const Duration(milliseconds: 420) : Duration.zero,
              curve: Curves.easeOutBack,
              child: AnimatedOpacity(
                opacity: alert == null ? 0 : 1,
                duration: animate ? const Duration(milliseconds: 250) : Duration.zero,
                child: alert == null
                    ? const SizedBox(height: 1)
                    : _AlertBanner(
                        alert: alert,
                        onClose: _dismiss,
                        onOpen: () {
                          _dismiss();
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(builder: (_) => const InboxScreen()),
                          );
                        },
                      ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _AlertBanner extends StatelessWidget {
  const _AlertBanner({required this.alert, required this.onClose, required this.onOpen});

  final SystemAlert alert;
  final VoidCallback onClose;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final color = alertColor(alert.kind);
    return Dismissible(
      key: ValueKey('alert-${alert.id}'),
      direction: DismissDirection.up,
      onDismissed: (_) => onClose(),
      child: PulseGlow(
        color: color,
        radius: 18,
        child: SystemPanel(
          accent: color,
          color: Hx.panelHigh,
          padding: const EdgeInsets.all(14),
          onTap: onOpen,
          child: Row(
            children: [
              Icon(alertIcon(alert.kind), color: color),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '[ ${alert.title} ]',
                      style: text.titleSmall!.copyWith(color: color),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      alert.body,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: text.bodySmall!.copyWith(height: 1.35),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
