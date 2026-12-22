import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../domain/backup.dart';
import '../domain/engine.dart';
import '../domain/extras.dart';
import '../domain/heart.dart';
import '../domain/tracking_models.dart';
import '../domain/models.dart';
import '../domain/notification_planner.dart';
import 'health_service.dart';
import 'notification_service.dart';

/// Where the save file lives. Swap this for a synced store later without
/// touching the rest of the app.
abstract class SaveStore {
  Future<String?> read();
  Future<void> write(String data);
  Future<void> clear();
}

class PrefsSaveStore implements SaveStore {
  static const _key = 'hunter_system_save_v1';

  @override
  Future<String?> read() async =>
      (await SharedPreferences.getInstance()).getString(_key);

  @override
  Future<void> write(String data) async {
    await (await SharedPreferences.getInstance()).setString(_key, data);
  }

  @override
  Future<void> clear() async {
    await (await SharedPreferences.getInstance()).remove(_key);
  }
}

class MemorySaveStore implements SaveStore {
  String? data;
  @override
  Future<String?> read() async => data;
  @override
  Future<void> write(String d) async => data = d;
  @override
  Future<void> clear() async => data = null;
}

final saveStoreProvider = Provider<SaveStore>((ref) => PrefsSaveStore());

final appProvider = NotifierProvider<AppController, AppState>(AppController.new);

/// Which bottom tab is showing.
final tabProvider = NotifierProvider<TabIndex, int>(TabIndex.new);

class TabIndex extends Notifier<int> {
  @override
  int build() => 0;
  void go(int index) => state = index;
}

String todayKey() => dateKey(DateTime.now());

class AppController extends Notifier<AppState> {
  SaveStore get _store => ref.read(saveStoreProvider);

  @override
  AppState build() {
    Future.microtask(_load);
    return AppState();
  }

  Future<void> _load() async {
    AppState loaded;
    try {
      final raw = await _store.read();
      loaded = raw == null
          ? AppState(loaded: true)
          : AppState.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (e) {
      // A corrupt save should not lock the player out of the app.
      debugPrint('Could not read save: $e');
      loaded = AppState(loaded: true);
    }
    loaded.loaded = true;
    Engine.tick(loaded, DateTime.now());
    state = loaded;
    _save();
    _syncNotifications();
    syncSteps();
  }

  void _commit() {
    state = state.touch();
    _save();
    _scheduleNotificationSync();
  }

  Timer? _syncTimer;

  /// Rebuilds the phone notifications a moment after the last change, so a
  /// burst of edits only reschedules once.
  void _scheduleNotificationSync() {
    _syncTimer?.cancel();
    _syncTimer = Timer(const Duration(seconds: 2), _syncNotifications);
  }

  String _lastPlanSignature = '';

  Future<void> _syncNotifications() async {
    if (!state.loaded || state.player == null) return;
    try {
      final plan = NotificationPlanner.plan(state, DateTime.now());
      // Rescheduling dozens of notifications is slow, so only do it when the
      // list actually changed (finishing a set or logging water does not).
      final signature = plan
          .map((n) => '${n.id}|${n.at.millisecondsSinceEpoch}|${n.title}|${n.body}')
          .join(';');
      if (signature == _lastPlanSignature) return;
      await ref.read(notificationServiceProvider).sync(plan);
      _lastPlanSignature = signature;
    } catch (e) {
      debugPrint('Notification sync failed: $e');
    }
  }

  Timer? _saveTimer;
  bool _savePending = false;

  /// Saves shortly after the last change. Writing the whole save on every tap
  /// is slow, so rapid changes (a set, a glass of water) are batched.
  void _save() {
    _savePending = true;
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 600), flushSave);
  }

  /// Writes any pending change now. Called when the app goes to the background.
  Future<void> flushSave() async {
    _saveTimer?.cancel();
    if (!_savePending) return;
    _savePending = false;
    try {
      await _store.write(jsonEncode(state.toJson()));
    } catch (e) {
      debugPrint('Could not write save: $e');
    }
  }

  String _now() => DateTime.now().toIso8601String();

  /// Call when the app returns to the foreground: a new day may have started.
  void refreshDay() => tick();

  /// Runs clock-driven events (new day, emergency quests, expiry). Called on
  /// resume and about once a minute while the app is open.
  void tick() {
    if (!state.loaded || state.player == null) return;
    if (Engine.tick(state, DateTime.now())) _commit();
    syncSteps();
  }

  Quest? enterGate(String programId) {
    final q = Engine.enterGate(state, todayKey(), programId);
    if (q != null) _commit();
    return q;
  }

  bool buy(String itemId) {
    final ok = Engine.buy(state, itemId);
    if (ok) _commit();
    return ok;
  }

  void markAlertsRead() {
    if (state.unreadAlerts == 0) return;
    Engine.markAllRead(state);
    _commit();
  }

  void clearAlerts() {
    state.alerts.clear();
    _commit();
  }

  /// Turns phone notifications on or off, asking for permission when
  /// turning them on. Returns false if the phone refused.
  Future<bool> setNotifications(bool on) async {
    final service = ref.read(notificationServiceProvider);
    var allowed = true;
    if (on) allowed = await service.requestPermission();
    updatePlayer((p) => p.notifications = on);
    if (!on) await service.cancelAll();
    return allowed;
  }

  void setReminderHour(int hour) => updatePlayer((p) => p.reminderHour = hour);

  Future<void> sendTestNotification() async {
    final service = ref.read(notificationServiceProvider);
    await service.requestPermission();
    await service.showTest();
  }

  void createPlayer(Player player) {
    Engine.startNewPlayer(state, player, todayKey());
    _commit();
  }

  void submitReadiness({
    required int energy,
    required int soreness,
    required int sleep,
    required bool pain,
  }) {
    Engine.submitReadiness(
      state,
      Readiness(
        dateKey: todayKey(),
        energy: energy,
        soreness: soreness,
        sleep: sleep,
        pain: pain,
      ),
    );
    _commit();
  }

  bool regenerateDaily({int? minutes, QuestFocus? focus}) {
    final ok = Engine.regenerateDaily(state, todayKey(), minutes: minutes, focus: focus);
    if (ok) _commit();
    return ok;
  }

  Quest? addBonusQuest({required int minutes, QuestFocus? focus}) {
    final q = Engine.addBonusQuest(state, todayKey(), minutes: minutes, focus: focus);
    if (q != null) _commit();
    return q;
  }

  bool logSet(Quest quest, int taskIndex, int amount) {
    final best = Engine.logSet(state, quest, taskIndex, amount);
    _commit();
    return best;
  }

  void skipTask(Quest quest, int taskIndex) {
    Engine.skipTask(quest, taskIndex);
    _commit();
  }

  void swapTask(Quest quest, int taskIndex, String exerciseId) {
    Engine.swapTask(state, quest, taskIndex, exerciseId);
    _commit();
  }

  QuestResult? finishQuest(Quest quest) {
    final result = Engine.finishQuest(state, quest, at: _now());
    _commit();
    if (result != null) _shareWorkout(quest);
    return result;
  }

  /// Saves the equipment the player has and updates today's quests to match.
  EquipmentChange setEquipment(Set<Equipment> equipment) {
    final change = Engine.setEquipment(state, equipment, todayKey());
    if (change.any) _commit();
    return change;
  }

  // ---- Lifts, body, water -------------------------------------------------

  LiftResult logLift(String exerciseId, double kg, int reps) {
    final result = Extras.logLift(
      state,
      exerciseId,
      kg,
      reps,
      todayKey(),
      at: DateTime.now().toIso8601String(),
    );
    _commit();
    return result;
  }

  void addMeasurement(Measurement m) {
    Extras.addMeasurement(state, m);
    _commit();
  }

  void addWater(int ml) {
    Extras.addWater(state, todayKey(), ml, at: DateTime.now().toIso8601String());
    _commit();
  }

  // ---- Routines and plans ----------------------------------------------------

  void saveRoutine(Routine r) {
    Extras.saveRoutine(state, r);
    _commit();
  }

  void deleteRoutine(String id) {
    Extras.deleteRoutine(state, id);
    _commit();
  }

  Quest? enterRoutine(String id) {
    final q = Extras.enterRoutine(state, todayKey(), id);
    if (q != null) _commit();
    return q;
  }

  void startPlan(String id) {
    if (Extras.startPlan(state, id)) _commit();
  }

  void stopPlan() {
    Extras.stopPlan(state);
    _commit();
  }

  Quest? enterPlanSession() {
    final q = Extras.enterPlanSession(state, todayKey());
    if (q != null) _commit();
    return q;
  }

  // ---- Skill tree --------------------------------------------------------------

  bool upgradePerk(String id) {
    final p = state.player;
    if (p == null || !Perks.upgrade(p, id)) return false;
    _commit();
    return true;
  }

  bool resetPerks() {
    final p = state.player;
    if (p == null || !Perks.reset(p)) return false;
    _commit();
    return true;
  }

  bool takeRestDay() {
    final ok = Engine.takeRestDay(state, todayKey());
    if (ok) _commit();
    return ok;
  }

  // ---- Backup -------------------------------------------------------------

  /// The whole save as one text code. Empty if there is no hunter yet.
  String exportBackup() => state.player == null ? '' : Backup.encode(state);

  /// Replaces the current save with a backup code. Returns null on success,
  /// or a message to show the player. Nothing changes if the code is bad.
  String? restoreBackup(String code) {
    try {
      final restored = Backup.decode(code);
      restored.loaded = true;
      Engine.tick(restored, DateTime.now());
      state = restored;
      _commit();
      _syncNotifications();
      return null;
    } on FormatException catch (e) {
      return e.message;
    }
  }

  // ---- Health sync --------------------------------------------------------

  DateTime? _lastStepSync;

  /// Saves a finished quest to Apple Health / Health Connect as a workout.
  /// Runs in the background; a failure never affects the quest.
  Future<void> _shareWorkout(Quest quest) async {
    final p = state.player;
    if (p == null || !p.healthSync || quest.progress <= 0) return;
    final minutes = Engine.workoutMinutes(quest);
    final end = DateTime.now();
    try {
      await ref.read(healthServiceProvider).writeWorkout(
            kind: Engine.workoutKindFor(quest),
            start: end.subtract(Duration(minutes: minutes)),
            end: end,
            title: quest.title,
          );
    } catch (e) {
      debugPrint('Workout not shared: $e');
    }
  }

  /// Reads today's steps and pays any new step gold. Skips if it ran in the
  /// last 5 minutes unless [force] is set.
  Future<void> syncSteps({bool force = false}) async {
    final p = state.player;
    if (p == null || !p.healthSync) return;
    final now = DateTime.now();
    if (!force && _lastStepSync != null && now.difference(_lastStepSync!).inMinutes < 5) {
      return;
    }
    _lastStepSync = now;
    _refreshWatch();
    final steps = await ref.read(healthServiceProvider).todaySteps();
    ref.read(healthStepsProvider.notifier).set(steps);
    if (steps == null) return;
    if (Engine.claimStepGold(state, todayKey(), steps, at: now.toIso8601String()) > 0) {
      _commit();
    }
  }

  /// Reads last night's sleep and resting heart rate from the watch's data.
  Future<void> _refreshWatch() async {
    try {
      final health = ref.read(healthServiceProvider);
      final sleep = await health.sleepMinutesLastNight();
      final resting = await health.restingHeartRate();
      final snapshot = WatchSnapshot(sleepMinutes: sleep, restingHr: resting);
      ref.read(watchSnapshotProvider.notifier).set(snapshot.hasAny ? snapshot : null);
    } catch (e) {
      debugPrint('Watch data not read: $e');
    }
  }

  /// Saves the heart rate recorded during a quest.
  void saveHeart(Quest quest, List<int> samples) {
    final p = state.player;
    if (p == null) return;
    final summary = HeartRate.summarize(samples, p.maxHr);
    if (summary == null) return;
    quest.avgHr = summary.avg;
    quest.maxHr = summary.max;
    _commit();
  }

  /// Remembers (or forgets, with an empty id) the Bluetooth heart-rate sensor.
  void setHeartDevice(String id, String name) {
    updatePlayer((p) {
      p.hrDeviceId = id;
      p.hrDeviceName = name;
    });
  }

  /// Turns sync on (asking the phone for permission) or off.
  /// Returns false if the phone refused or Health is not available.
  Future<bool> setHealthSync(bool on) async {
    if (!on) {
      updatePlayer((p) => p.healthSync = false);
      ref.read(healthStepsProvider.notifier).set(null);
      return true;
    }
    final ok = await ref.read(healthServiceProvider).connect();
    if (ok) {
      updatePlayer((p) => p.healthSync = true);
      await syncSteps(force: true);
    }
    return ok;
  }

  /// Applies edits to the player and rebuilds today's quest if it has not
  /// been started, so the change takes effect immediately.
  void updatePlayer(void Function(Player) edit, {bool affectsQuests = false}) {
    final p = state.player;
    if (p == null) return;
    edit(p);
    if (affectsQuests) Engine.regenerateDaily(state, todayKey());
    _commit();
  }

  Future<void> resetEverything() async {
    await _store.clear();
    state = AppState(loaded: true);
  }
}
