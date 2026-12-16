import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/audio/audio_service.dart';
import '../core/audio/feedback_director.dart';
import '../features/ingredients/domain/game_catalog.dart';
import '../features/orders/domain/order_factory.dart';
import '../features/progression/domain/level_config.dart';
import '../features/progression/domain/progress_manager.dart';
import '../features/progression/domain/reward_manager.dart';
import '../features/restaurant/data/save_game_manager.dart';
import '../features/restaurant/domain/game_event.dart';
import '../features/restaurant/domain/game_session.dart';
import '../features/restaurant/domain/restaurant_game_controller.dart';
import '../features/settings/domain/game_settings.dart';
import '../features/update/data/update_source.dart';
import '../features/update/domain/update_rule.dart';
import '../features/upgrades/domain/upgrade.dart';

/// Overridden in `main` once loaded.
final catalogProvider = Provider<GameCatalog>((_) => throw UnimplementedError());
final saveProvider = Provider<SaveGameManager>((_) => throw UnimplementedError());
final audioProvider = Provider<AudioService>((_) => const SilentAudio());
final feedbackProvider = Provider<FeedbackDirector>((ref) => FeedbackDirector(ref.watch(audioProvider)));

final settingsProvider = NotifierProvider<SettingsNotifier, GameSettings>(SettingsNotifier.new);

class SettingsNotifier extends Notifier<GameSettings> {
  @override
  GameSettings build() {
    final s = ref.read(saveProvider).loadSettings();
    _apply(s);
    return s;
  }

  void _apply(GameSettings s) {
    ref.read(audioProvider)
      ..setSound(s.sound)
      ..setMusic(s.music);
    ref.read(feedbackProvider).haptics = s.haptics;
  }

  void update(GameSettings s) {
    state = s;
    _apply(s);
    unawaited(ref.read(saveProvider).saveSettings(s));
  }
}

/// Null when no update address is configured.
final updateSourceProvider = Provider<UpdateSource?>((_) => null);

/// The rule this version breaks, or null while it may run.
final updateProvider = NotifierProvider<UpdateNotifier, UpdateRule?>(UpdateNotifier.new);

class UpdateNotifier extends Notifier<UpdateRule?> {
  static const _every = Duration(minutes: 10);
  DateTime? _checkedAt;
  bool _busy = false;

  @override
  UpdateRule? build() {
    unawaited(Future(check));
    return null;
  }

  /// Runs at launch and on return to the app. Offline or on any failure the last known rule stands,
  /// and with none the game simply opens.
  Future<void> check() async {
    final source = ref.read(updateSourceProvider), at = _checkedAt;
    if (source == null || _busy || (state == null && at != null && DateTime.now().difference(at) < _every)) return;
    _busy = true;
    try {
      final save = ref.read(saveProvider), version = await source.installedVersion();
      void apply(UpdateRule? r) => state = r != null && r.blocks(version) ? r : null;
      apply(save.loadUpdateRule());
      final rule = await source.fetch();
      _checkedAt = DateTime.now();
      apply(rule);
      await save.saveUpdateRule(rule);
    } catch (e) {
      debugPrint('Update check skipped: $e');
    } finally {
      _busy = false;
    }
  }
}

class ProgressView {
  const ProgressView(this.data, this.revision);
  final PlayerProgress data;
  final int revision;
}

final progressProvider = NotifierProvider<ProgressNotifier, ProgressView>(ProgressNotifier.new);

class ProgressNotifier extends Notifier<ProgressView> {
  static const manager = ProgressManager();

  @override
  ProgressView build() => ProgressView(ref.read(saveProvider).loadProgress(), 0);

  PlayerProgress get data => state.data;

  Future<void> _commit() {
    state = ProgressView(data, state.revision + 1);
    return ref.read(saveProvider).saveProgress(data);
  }

  Future<void> claim(DayResult r) async {
    if (manager.claim(data, r)) await _commit();
  }

  String? buy(Upgrade u) {
    final r = manager.buy(data, u);
    if (r.ok) unawaited(_commit());
    return r.message;
  }

  void finishTutorialStep(String id) {
    if (data.tutorialSteps.add(id)) unawaited(_commit());
  }

  void skipTutorial() {
    data.tutorialSkipped = true;
    unawaited(_commit());
  }

  Future<void> reset() async {
    await ref.read(saveProvider).resetAll();
    state = ProgressView(PlayerProgress(), state.revision + 1);
  }
}

class GameView {
  const GameView(this.game, this.revision, [this.result]);
  final RestaurantGameController game;
  final int revision;

  /// Set once the day is over and its rewards are banked.
  final DayResult? result;

  GameSession get session => game.session;
}

final gameProvider = NotifierProvider<GameNotifier, GameView?>(GameNotifier.new);

/// Connects widgets, the clock, saving and feedback to the engine.
class GameNotifier extends Notifier<GameView?> {
  /// Game time for progress painters. Listening does not rebuild widgets.
  final ValueNotifier<int> clock = ValueNotifier(0);
  final _listeners = <void Function(GameEvent)>[];
  DateTime? _suspendedAt;
  int _sinceSave = 0;
  bool _dirty = false;

  @override
  GameView? build() => null;

  void addEventListener(void Function(GameEvent) f) => _listeners.add(f);
  void removeEventListener(void Function(GameEvent) f) => _listeners.remove(f);

  void startLevel(LevelConfig level, GameMode mode, {int? timeLimitMs}) {
    final p = ref.read(progressProvider).data, c = ref.read(catalogProvider), seed = Random().nextInt(1 << 30);
    _open(
      GameSession(
        runId: '${DateTime.now().microsecondsSinceEpoch}-$seed',
        mode: mode,
        level: level,
        effects: UpgradeEffects.resolve(c.upgrades, p.upgrades),
        timeLimitMs: timeLimitMs,
        seed: seed,
      ),
    );
    unawaited(ref.read(saveProvider).saveSession(state!.session));
  }

  void startMode(GameMode mode, {int orders = 5, int? timeLimitMs}) {
    final p = ref.read(progressProvider).data, c = ref.read(catalogProvider);
    final kitchen = UpgradeEffects.resolve(c.upgrades, p.upgrades).kitchenLevel;
    startLevel(
      OrderFactory(c).levelFor(mode, day: p.highestDay, kitchenLevel: kitchen, seed: Random().nextInt(1 << 30), orders: orders),
      mode,
      timeLimitMs: timeLimitMs,
    );
  }

  /// Continues a saved day, paused, with time away already applied.
  bool restore() {
    final saved = ref.read(saveProvider).loadSession();
    if (saved == null || saved.session.finished) return false;
    _open(saved.session);
    state!.game
      ..returnFromAway(DateTime.now().difference(saved.savedAt).inMilliseconds)
      ..setPaused(true);
    _flush();
    return true;
  }

  void _open(GameSession s) {
    final g = RestaurantGameController(ref.read(catalogProvider), s, day: ref.read(progressProvider).data.highestDay);
    clock.value = s.clockMs;
    _suspendedAt = null;
    state = GameView(g, g.revision);
  }

  /// Runs a player command, then publishes whatever changed.
  T? act<T>(T Function(RestaurantGameController g) f) {
    final v = state;
    if (v == null) return null;
    final r = f(v.game);
    _flush();
    return r;
  }

  void tick(int dtMs) {
    final v = state;
    if (v == null || _suspendedAt != null || v.result != null) return;
    v.game.tick(dtMs);
    clock.value = v.game.now;
    _flush();
    if (_dirty && (_sinceSave += dtMs) > 2500) _save();
  }

  void _flush() {
    final v = state;
    if (v == null || v.result != null) return;
    final feedback = ref.read(feedbackProvider);
    for (final e in v.game.drainEvents()) {
      feedback.handle(e);
      for (final f in List.of(_listeners)) {
        f(e);
      }
    }
    if (v.session.finished) {
      final r = v.game.result;
      state = GameView(v.game, v.game.revision, r);
      _dirty = false;
      unawaited(_bank(r));
    } else if (v.game.revision != v.revision) {
      _dirty = true;
      state = GameView(v.game, v.game.revision);
    }
  }

  /// Rewards are stored before the session is removed; a repeat claim pays nothing.
  Future<void> _bank(DayResult r) async {
    await ref.read(progressProvider.notifier).claim(r);
    await ref.read(saveProvider).clearSession();
  }

  void _save() {
    final v = state;
    if (v == null || v.result != null) return;
    _dirty = false;
    _sinceSave = 0;
    unawaited(ref.read(saveProvider).saveSession(v.session));
  }

  void suspend() {
    if (state == null || _suspendedAt != null) return;
    _suspendedAt = DateTime.now();
    _save();
  }

  void wake() {
    final at = _suspendedAt;
    if (at == null) return;
    _suspendedAt = null;
    act((g) => g.returnFromAway(DateTime.now().difference(at).inMilliseconds));
  }

  /// Leaves the kitchen, keeping an unfinished day for later.
  void leave() {
    _save();
    state = null;
  }

  Future<void> abandon() async {
    state = null;
    await ref.read(saveProvider).clearSession();
  }
}

/// The bowl the player is working with.
final selectedIngredientProvider = StateProvider<String?>((_) => null);
