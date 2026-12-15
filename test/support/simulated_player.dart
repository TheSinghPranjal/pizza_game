import 'package:pizza_game/features/ingredients/domain/ingredient.dart';
import 'package:pizza_game/features/kitchen/domain/kitchen_task.dart';
import 'package:pizza_game/features/orders/domain/order.dart';
import 'package:pizza_game/features/oven/domain/oven_manager.dart';
import 'package:pizza_game/features/pizza_builder/domain/pizza.dart';
import 'package:pizza_game/features/restaurant/domain/restaurant_game_controller.dart';

import 'harness.dart';

/// Plays through the public commands, one action at a time, paying a human-like
/// time cost for each. [pace] 1 is a practised player; 1.6 is a relaxed child.
class SimulatedPlayer {
  SimulatedPlayer(this.g, {this.pace = 1});

  final RestaurantGameController g;
  final double pace;

  void _spend(int ms) => wait(g, (ms * pace).round());

  void playDay({int maxMs = 60 * 60 * 1000}) {
    while (!g.session.finished) {
      if (g.now > maxMs) throw StateError('day never finished');
      if (!_act()) _spend(250);
    }
  }

  bool _do(bool ok, int ms) {
    if (ok) _spend(ms);
    return ok;
  }

  bool _act() {
    final s = g.session;
    for (final o in s.openOrders.toList()) {
      final p = s.pizzaFor(o.id);
      if (p?.stage == PizzaStage.boxed) return _do(g.servePizza(p!.id, o.id).ok, 1200);
    }
    for (final p in s.pizzas.where((p) => p.stage == PizzaStage.baking).toList()) {
      if (g.oven.taskFor(p.id)!.status == TaskStatus.ready) return _do(g.removeFromOven(p.id).ok, 1000);
    }
    for (final o in s.openOrders.toList()) {
      if (o.status == OrderStatus.waiting) return _do(g.acceptOrder(o.id).ok, 900);
    }
    for (final o in s.openOrders.toList()) {
      final p = s.pizzaFor(o.id);
      if (p?.stage != PizzaStage.cutting) continue;
      g.selectOrder(o.id);
      if (p!.plannedSlices == 0) return _do(g.planSlices(o.spec.sliceCount).ok, 700);
      return p.isFullyCut ? _do(g.boxPizza().ok, 800) : _do(g.cutPizza().ok, 700);
    }
    for (final st in const [StationId.sauce, StationId.meat]) {
      if (g.preparation.current(st)?.status == TaskStatus.ready && g.collect(st).ok) return _do(true, 800);
    }
    final queue = s.openOrders.toList()..sort((a, b) => a.patienceLeftMs.compareTo(b.patienceLeftMs));
    for (final o in queue) {
      if (_assemble(o)) return true;
    }
    return _continuePrep();
  }

  bool _assemble(CustomerOrder o) {
    final spec = o.spec, s = g.session;
    var p = s.pizzaFor(o.id);
    if (p == null) {
      final base = s.doughRack.where((d) => d.size == spec.size && d.crust == spec.crust).firstOrNull;
      if (base == null) return _roll(spec);
      g.selectOrder(o.id);
      return _do(g.placeBase(base.id).ok, 900);
    }
    if (p.stage != PizzaStage.assembling) return false;
    g.selectOrder(o.id);
    if (p.sauceId == null) {
      if (g.inventory.prepared(spec.sauceId) < 1) return _prep(spec.sauceId) || _prepAhead(spec);
      spreadAll(g, spec.sauceId);
      return _do(true, 3200);
    }
    for (final id in {spec.cheeseId, ...spec.toppings.map((t) => t.id)}) {
      if (p.countOf(id) >= spec.required(id)) continue;
      if (g.inventory.prepared(id) < 1) {
        if (_prep(id)) return true;
        continue;
      }
      if (g.autoPlace(id).ok) return _do(true, 480);
    }
    final complete = {spec.cheeseId, ...spec.toppings.map((t) => t.id)}.every((id) => p.countOf(id) >= spec.required(id));
    return complete && _do(g.sendToOven().ok, 1000);
  }

  bool _prepAhead(OrderSpec spec) {
    for (final id in spec.ingredientIds) {
      if (g.inventory.prepared(id) < spec.required(id) && _prep(id)) return true;
    }
    return false;
  }

  bool _roll(OrderSpec spec) {
    if (g.session.raw['dough'] == 0) return _restock('dough');
    if (g.session.dough == null) {
      if (g.session.doughRack.length >= g.dough.rackCapacity) return false;
      return _do(g.takeDough().ok, 700);
    }
    g.setCrust(spec.crust);
    if (g.session.dough!.size == spec.size) return _do(g.confirmDough().ok, 700);
    g.rollDough(1.2, 1.2);
    return _do(true, 450);
  }

  bool _restock(String id) => g.deliveryOf(id) == null && _do(g.restock(id).ok, 800);

  /// Starts or continues preparing [id]. False when only waiting would help.
  bool _prep(String id) {
    final station = g.catalog.ingredient(id).prep.station, t = g.preparation.current(station);
    if (t == null) {
      if (g.inventory.raw(id) < 1) return _restock(id);
      return _do(g.startPreparation(id).ok, 800);
    }
    return _step(station, t);
  }

  bool _step(StationId station, KitchenTask t) {
    if (t.status != TaskStatus.inProgress || t.step.type.isTimed) return false;
    return switch (t.step.type) {
      StepType.add => _do(g.addSauceItem(t.step.items.firstWhere((e) => !t.addedItems.contains(e))).ok, 700),
      StepType.stir => _do(g.stir(.5).ok, 450),
      StepType.grate => _do(g.grate(1).ok, 450),
      StepType.chop => _do(g.chop(station).ok, 420),
      _ => false,
    };
  }

  bool _continuePrep() {
    for (final st in const [StationId.vegetable, StationId.meat, StationId.cheese, StationId.sauce]) {
      final t = g.preparation.current(st);
      if (t != null && _step(st, t)) return true;
    }
    return false;
  }

  /// True while every zone rule holds; used by tests to check nothing burned.
  bool get burntAny => g.session.pizzas.any((p) => OvenManager.zoneOf(p.bakeLevel) == BakeZone.burnt);
}
