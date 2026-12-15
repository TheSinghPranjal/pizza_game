import 'dart:math' as math;

import '../../../core/constants/tuning.dart';
import '../../../core/errors/action_result.dart';
import '../../ingredients/domain/game_catalog.dart';
import '../../ingredients/domain/ingredient.dart';
import '../../ingredients/domain/ingredient_inventory_service.dart';
import '../../orders/domain/order.dart';
import '../../pizza_builder/domain/pizza.dart';
import '../../restaurant/domain/game_session.dart';
import 'kitchen_task.dart';
import 'kitchen_task_manager.dart';

/// Runs any data-defined preparation at any station.
class PreparationService {
  PreparationService(this.catalog, this.session, this.inventory, this.tasks);

  final GameCatalog catalog;
  final GameSession session;
  final IngredientInventoryService inventory;
  final KitchenTaskManager tasks;

  int get _now => session.clockMs;

  KitchenTask? current(StationId station) => tasks.at(station.name);

  ActionResult start(String ingredientId) {
    final ing = catalog.ingredient(ingredientId);
    final busy = current(ing.prep.station);
    if (busy != null) {
      if (busy.ingredientId == ingredientId) return const ActionResult.done();
      if (busy.status == TaskStatus.ready) return const ActionResult.refused('Collect what is ready first');
      if (busy.stepIndex > 0 || busy.stepWork > 0) return const ActionResult.refused('Finish this one first');
      tasks.cancel(busy);
    }
    if (inventory.raw(ingredientId) < ing.prep.rawCost) return ActionResult.refused('Out of ${ing.name.toLowerCase()}. Order more!');
    if (!inventory.hasRoom(ingredientId)) return ActionResult.refused('The ${ing.name.toLowerCase()} bowl is full');
    tasks.start(
      KitchenTask(
        taskId: session.newId('t'),
        stationKey: ing.prep.station.name,
        station: ing.prep.station,
        taskType: TaskType.preparation,
        ingredientId: ingredientId,
        steps: [for (final s in ing.prep.steps) _upgraded(s)],
        outputQuantity: _output(ing),
        startedAt: _now,
      ),
    );
    return const ActionResult.done();
  }

  PrepStep _upgraded(PrepStep s) => s.type == StepType.chop ? PrepStep(s.type, work: math.max(2, (s.work / session.effects.chopPower).ceil()).toDouble()) : s;

  int _output(Ingredient i) =>
      i.isCheese ? (i.prep.outputQuantity * session.effects.cheeseYield).round() : i.prep.outputQuantity + (i.isSauce ? session.effects.sauceBonus : 0);

  /// Adds hand work of [type]. Returns the task when the gesture counted.
  KitchenTask? work(StationId station, StepType type, double amount) {
    final t = current(station);
    if (t == null || t.status != TaskStatus.inProgress || t.step.type != type) return null;
    tasks.addWork(t, amount, _now);
    if (t.status == TaskStatus.ready) collect(t);
    return t;
  }

  /// Moves finished output into its bowl. Pays out exactly once.
  ActionResult collect(KitchenTask t) {
    final ing = catalog.ingredient(t.ingredientId!);
    if (t.status != TaskStatus.ready) return const ActionResult.refused('Not ready yet');
    if (!inventory.hasRoom(ing.id)) return ActionResult.refused('The ${ing.name.toLowerCase()} bowl is full');
    if (!tasks.complete(t)) return const ActionResult.refused('Already collected');
    inventory.convert(ing.id, rawCost: ing.prep.rawCost, output: t.outputQuantity);
    return const ActionResult.done();
  }

  ActionResult cancel(StationId station) {
    final t = current(station);
    if (t == null || !tasks.cancel(t)) return const ActionResult.refused('Nothing to put away');
    if (station == StationId.dough) session.dough = null;
    return const ActionResult.done();
  }
}

/// Rolling, tossing and shaping.
class DoughPreparationService {
  DoughPreparationService(this._prep);

  final PreparationService _prep;
  GameSession get _s => _prep.session;

  int get rackCapacity => Tuning.doughCapacity + _s.effects.storageBonus ~/ 8;

  ActionResult begin() {
    if (_s.dough != null) return const ActionResult.done();
    if (_s.doughRack.length >= rackCapacity) return const ActionResult.refused('The dough rack is full');
    if (_prep.inventory.raw('dough') < 1) return const ActionResult.refused('Out of dough. Order more!');
    _prep.tasks.start(
      KitchenTask(
        taskId: _s.newId('t'),
        stationKey: StationId.dough.name,
        station: StationId.dough,
        taskType: TaskType.dough,
        ingredientId: 'dough',
        steps: const [PrepStep(StepType.roll, work: 1)],
        outputQuantity: 1,
        startedAt: _s.clockMs,
      ),
    );
    _s.dough = DoughWork();
    return const ActionResult.done();
  }

  /// [dx], [dy] are rolling distances in work-surface widths. Rolling one way mostly
  /// stretches that way, but never punishes a child who only rolls sideways.
  void roll(double dx, double dy) {
    final d = _s.dough;
    if (d == null) return;
    final k = .085 * _s.effects.doughSpeed;
    final ax = dx.abs() * k, ay = dy.abs() * k;
    d.sx = (d.sx + ax * .64 + ay * .36).clamp(0, 1);
    d.sy = (d.sy + ay * .64 + ax * .36).clamp(0, 1);
  }

  /// Evens out the shape.
  bool toss() {
    final d = _s.dough;
    if (d == null || d.size == null) return false;
    d.sx = d.sy = d.radius;
    d.tosses++;
    return true;
  }

  void setCrust(CrustType c) => _s.dough?.crust = c;

  ActionResult confirm() {
    final d = _s.dough, t = _prep.current(StationId.dough);
    if (d == null || t == null) return const ActionResult.refused('Take some dough first');
    final size = d.size;
    if (size == null) return const ActionResult.refused('Roll it a little bigger');
    if (!_prep.inventory.consumeRaw('dough', 1)) return const ActionResult.refused('Out of dough. Order more!');
    _prep.tasks.finishNow(t, _s.clockMs);
    _prep.tasks.complete(t);
    _s.doughRack.add(DoughBase(_s.newId('d'), size, d.crust, d.shapeQuality));
    _s.dough = null;
    return const ActionResult.done();
  }
}

class CheesePreparationService {
  CheesePreparationService(this._prep);
  final PreparationService _prep;

  /// [passes]: one full rub along the grater is 1.
  KitchenTask? grate(double passes) => _prep.work(StationId.cheese, StepType.grate, passes);
}

/// Chopping for vegetables and meats; the cutting pattern comes from the ingredient.
class VegetablePreparationService {
  VegetablePreparationService(this._prep);
  final PreparationService _prep;

  KitchenTask? chop([StationId station = StationId.vegetable]) => _prep.work(station, StepType.chop, 1);
}

/// One pot holds one sauce, so sauces cannot be mixed by accident.
class SaucePreparationService {
  SaucePreparationService(this._prep);
  final PreparationService _prep;

  ActionResult addItem(String itemId) {
    final t = _prep.current(StationId.sauce);
    if (t == null || t.status != TaskStatus.inProgress || t.step.type != StepType.add) return const ActionResult.refused('Choose a sauce first');
    if (!t.step.items.contains(itemId)) return const ActionResult.refused('That does not go in this sauce');
    if (t.addedItems.contains(itemId)) return const ActionResult.refused('That is already in the pot');
    t.addedItems.add(itemId);
    _prep.tasks.addWork(t, 1, _prep.session.clockMs);
    return const ActionResult.done();
  }

  /// [turns]: one full circle is 1.
  KitchenTask? stir(double turns) => _prep.work(StationId.sauce, StepType.stir, turns);
}
