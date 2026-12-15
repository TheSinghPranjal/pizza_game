import '../../../core/constants/tuning.dart';
import '../../../core/errors/action_result.dart';
import '../../ingredients/domain/ingredient.dart';
import '../../kitchen/domain/kitchen_task.dart';
import '../../kitchen/domain/kitchen_task_manager.dart';
import '../../orders/domain/order.dart';
import '../../pizza_builder/domain/pizza.dart';
import '../../restaurant/domain/game_session.dart';

enum BakeZone { raw, light, perfect, wellDone, burnt }

/// Oven slots, the waiting queue, and how far each pizza has baked.
class OvenManager {
  OvenManager(this._s, this._tasks);

  final GameSession _s;
  final KitchenTaskManager _tasks;

  int get ovenCount => _s.effects.ovenCount > _s.level.ovens ? _s.effects.ovenCount : _s.level.ovens;
  int get slotsPerOven => _s.effects.ovenSlots;
  static String key(int oven, int slot) => 'oven:$oven:$slot';

  KitchenTask? taskAt(int oven, int slot) => _tasks.at(key(oven, slot));
  KitchenTask? taskFor(String pizzaId) => _tasks.open.where((t) => t.taskType == TaskType.bake && t.pizzaId == pizzaId).firstOrNull;

  static BakeZone zoneOf(double level) => level < Tuning.lightFrom
      ? BakeZone.raw
      : level < Tuning.perfectFrom
      ? BakeZone.light
      : level < Tuning.wellDoneFrom
      ? BakeZone.perfect
      : level < Tuning.burntFrom
      ? BakeZone.wellDone
      : BakeZone.burnt;

  static double readyLevel(BakePreference b) => switch (b) {
    BakePreference.light => Tuning.lightReady,
    BakePreference.perfect => Tuning.perfectReady,
    BakePreference.wellDone => Tuning.wellDoneReady,
  };

  BakePreference _wanted(String orderId) => _s.order(orderId)?.spec.bake ?? BakePreference.perfect;

  ActionResult load(Pizza p) {
    if (p.stage != PizzaStage.assembling) return const ActionResult.refused('This pizza is already cooked');
    if (p.sauceId == null) return const ActionResult.refused('Spread some sauce first');
    for (var o = 0; o < ovenCount; o++) {
      for (var i = 0; i < slotsPerOven; i++) {
        if (taskAt(o, i) == null) {
          _start(p, key(o, i));
          return const ActionResult.done();
        }
      }
    }
    p.stage = PizzaStage.waitingForOven;
    _s.ovenQueue.add(p.id);
    return const ActionResult.done('Waiting for a free oven');
  }

  void _start(Pizza p, String slot) {
    final ready = readyLevel(_wanted(p.orderId));
    final crust = switch (p.crust) {
      CrustType.thin => .88,
      CrustType.regular => 1.0,
      CrustType.thick => 1.14,
    };
    _tasks.start(
      KitchenTask(
        taskId: _s.newId('t'),
        stationKey: slot,
        station: StationId.oven,
        taskType: TaskType.bake,
        orderId: p.orderId,
        pizzaId: p.id,
        steps: [PrepStep(StepType.bake, durationMs: (Tuning.bakeMs * ready * crust / _s.effects.ovenSpeed).round())],
        outputQuantity: 1,
        startedAt: _s.clockMs,
      ),
    );
    p.stage = PizzaStage.baking;
  }

  /// 1.0 is perfectly baked. Derived from the clock, so it needs no updates.
  double bakeLevel(Pizza p) {
    final t = taskFor(p.id);
    if (t == null) return p.bakeLevel;
    final want = _wanted(p.orderId), ready = readyLevel(want);
    final level = t.elapsedInStep(_s.clockMs) / t.step.durationMs * ready;
    if (_s.rules.canBurn) return level;
    final hold = switch (want) {
      BakePreference.light => .85,
      BakePreference.perfect => 1.2,
      BakePreference.wellDone => 1.85,
    };
    return level > hold ? hold : level;
  }

  /// Takes a pizza out, then loads the next one waiting into the free slot.
  ActionResult remove(Pizza p) {
    final t = taskFor(p.id);
    if (t == null) return const ActionResult.refused('That pizza is not in the oven');
    final level = bakeLevel(p);
    if (zoneOf(level) == BakeZone.raw) return const ActionResult.refused('Still raw. A little longer!');
    _tasks.finishNow(t, _s.clockMs);
    if (!_tasks.complete(t)) return const ActionResult.refused('Already taken out');
    p
      ..bakeLevel = level
      ..stage = PizzaStage.cutting
      ..revision += 1;
    if (zoneOf(level) == BakeZone.burnt) _s.burnt++;
    _loadNext(t.stationKey);
    return const ActionResult.done();
  }

  void _loadNext(String slot) {
    while (_s.ovenQueue.isNotEmpty) {
      final next = _s.pizza(_s.ovenQueue.removeAt(0));
      if (next != null && next.stage == PizzaStage.waitingForOven) {
        _start(next, slot);
        return;
      }
    }
  }

  /// Drops a pizza whose guest has gone, wherever it is.
  void forget(Pizza p) {
    _s.ovenQueue.remove(p.id);
    final t = taskFor(p.id);
    if (t != null) {
      _tasks.finishNow(t, _s.clockMs);
      _tasks.complete(t);
      _loadNext(t.stationKey);
    }
  }
}
