import 'dart:math' as math;

import '../../../core/constants/tuning.dart';
import '../../../core/errors/action_result.dart';
import '../../ingredients/domain/game_catalog.dart';
import '../../ingredients/domain/ingredient_inventory_service.dart';
import '../../orders/domain/order.dart';
import '../../restaurant/domain/game_session.dart';
import 'pizza.dart';

/// Everything that happens to a pizza on the board.
class PizzaBuilderService {
  PizzaBuilderService(this._catalog, this._s, this._inventory);

  final GameCatalog _catalog;
  final GameSession _s;
  final IngredientInventoryService _inventory;

  ActionResult placeBase(String orderId, String doughId) {
    if (_s.pizzaFor(orderId) != null) return const ActionResult.refused('This order already has a pizza');
    final i = _s.doughRack.indexWhere((d) => d.id == doughId);
    if (i < 0) return const ActionResult.refused('Roll some dough first');
    final d = _s.doughRack.removeAt(i);
    _s.pizzas.add(Pizza(id: _s.newId('p'), orderId: orderId, size: d.size, crust: d.crust, shapeQuality: d.shapeQuality));
    return const ActionResult.done();
  }

  ActionResult? _notOpen(Pizza p) => p.stage == PizzaStage.assembling ? null : const ActionResult.refused('This pizza is already cooked');

  ActionResult spreadSauce(Pizza p, String sauceId, double x, double y) {
    final closed = _notOpen(p);
    if (closed != null) return closed;
    if (x * x + y * y > 1) return const ActionResult.refused('Spread it on the dough');
    if (p.sauceId != null && p.sauceId != sauceId) return const ActionResult.refused('One sauce per pizza. Undo to change it');
    if (p.sauceId == null) {
      if (p.placements.isNotEmpty) return const ActionResult.refused('Sauce goes under the toppings');
      if (!_inventory.consumePrepared(sauceId, 1)) return ActionResult.refused('No ${_catalog.ingredient(sauceId).name.toLowerCase()} ready');
      p.sauceId = sauceId;
      p.history.add(Pizza.sauceEdit);
    }
    final before = p.sauceCells.length;
    for (final c in Pizza.sauceArea) {
      final (cx, cy) = Pizza.cellCentre(c);
      if ((cx - x) * (cx - x) + (cy - y) * (cy - y) <= Tuning.sauceBrush * Tuning.sauceBrush) p.sauceCells.add(c);
    }
    if (p.sauceCells.length == before) return const ActionResult.done();
    p.revision++;
    return const ActionResult.done('spread');
  }

  /// Puts one piece of cheese or topping at a point in the unit disc.
  ActionResult place(Pizza p, String id, double x, double y) {
    final closed = _notOpen(p);
    if (closed != null) return closed;
    final r = math.sqrt(x * x + y * y);
    if (r > 1.02) return const ActionResult.refused('Drop it on the pizza');
    if (p.placements.length >= Tuning.maxPlacements) return const ActionResult.refused('This pizza is piled high already');
    if (!_inventory.consumePrepared(id, 1)) return ActionResult.refused('No ${_catalog.ingredient(id).name.toLowerCase()} ready');
    final k = r > Tuning.toppingRadius ? Tuning.toppingRadius / r : 1.0;
    final n = _s.nextId++;
    p.placements.add(Placement(n, id, x * k, y * k, (n * 2.399963) % (2 * math.pi)));
    p.history.add(n);
    p.revision++;
    return const ActionResult.done();
  }

  /// Places the next pieces the order still needs, spread out evenly.
  ActionResult autoPlace(Pizza p, String id, OrderSpec spec, int pieces) {
    var placed = 0;
    ActionResult last = const ActionResult.refused('That is enough of that one');
    while (placed < pieces) {
      final half = _nextHalf(p, id, spec);
      if (half == null && !spec.isFree) break;
      final (x, y) = _openSpot(p, half ?? PizzaHalf.whole);
      last = place(p, id, x, y);
      if (!last.ok) break;
      placed++;
    }
    return placed > 0 ? const ActionResult.done() : last;
  }

  /// The half that still needs [id], or null when the order has enough.
  PizzaHalf? _nextHalf(Pizza p, String id, OrderSpec spec) {
    if (id == spec.cheeseId && p.countOf(id) < spec.cheeseCount) return PizzaHalf.whole;
    for (final t in spec.toppings.where((t) => t.id == id)) {
      final have = p.placements.where((q) => q.ingredientId == id && inHalf(q, t.half)).length;
      if (have < t.count) return t.half;
    }
    return null;
  }

  static bool inHalf(Placement q, PizzaHalf half) => switch (half) {
    PizzaHalf.whole => true,
    PizzaHalf.left => q.x < .05,
    PizzaHalf.right => q.x > -.05,
  };

  /// Best of several candidate points: the one farthest from existing pieces.
  (double, double) _openSpot(Pizza p, PizzaHalf half) {
    final rnd = math.Random(p.placements.length * 7919 + p.id.hashCode);
    var best = (0.0, 0.0), bestD = -1.0;
    for (var i = 0; i < 26; i++) {
      final a = rnd.nextDouble() * 2 * math.pi, r = math.sqrt(rnd.nextDouble()) * .74;
      var x = math.cos(a) * r;
      final y = math.sin(a) * r;
      if (half == PizzaHalf.left) x = -x.abs() * .9 - .08;
      if (half == PizzaHalf.right) x = x.abs() * .9 + .08;
      var d = 4.0;
      for (final q in p.placements) {
        final dd = (q.x - x) * (q.x - x) + (q.y - y) * (q.y - y);
        if (dd < d) d = dd;
      }
      if (d > bestD) (best, bestD) = ((x, y), d);
    }
    return best;
  }

  /// Moves a piece; dropping it off the pizza takes it away.
  ActionResult move(Pizza p, int placementId, double x, double y) {
    final closed = _notOpen(p);
    if (closed != null) return closed;
    final q = p.placements.where((e) => e.id == placementId).firstOrNull;
    if (q == null) return const ActionResult.refused('Nothing there');
    if (x * x + y * y > 1.1) return remove(p, placementId);
    q
      ..x = x.clamp(-.85, .85)
      ..y = y.clamp(-.85, .85);
    p.revision++;
    return const ActionResult.done();
  }

  ActionResult remove(Pizza p, int placementId) {
    final closed = _notOpen(p);
    if (closed != null) return closed;
    final i = p.placements.indexWhere((e) => e.id == placementId);
    if (i < 0) return const ActionResult.refused('Nothing there');
    _inventory.refundPrepared(p.placements.removeAt(i).ingredientId, 1);
    p.history.remove(placementId);
    p.revision++;
    return const ActionResult.done();
  }

  ActionResult undo(Pizza p) {
    final closed = _notOpen(p);
    if (closed != null) return closed;
    if (p.history.isEmpty) return const ActionResult.refused('Nothing to undo');
    if (p.history.last != Pizza.sauceEdit) return remove(p, p.history.last);
    p.history.removeLast();
    _inventory.refundPrepared(p.sauceId!, 1);
    p.sauceId = null;
    p.sauceCells.clear();
    p.revision++;
    return const ActionResult.done();
  }

  ActionResult planSlices(Pizza p, int slices) {
    if (p.stage != PizzaStage.cutting) return const ActionResult.refused('Bake it first');
    if (p.cuts > 0) return const ActionResult.refused('It is already being cut');
    p.plannedSlices = slices;
    p.revision++;
    return const ActionResult.done();
  }

  /// One swipe across the pizza makes one cut.
  ActionResult cut(Pizza p) {
    if (p.stage != PizzaStage.cutting) return const ActionResult.refused('Bake it first');
    if (p.plannedSlices == 0) return const ActionResult.refused('Choose how many slices');
    if (p.isFullyCut) return const ActionResult.refused('All cut! Box it up');
    p.cuts++;
    p.revision++;
    return const ActionResult.done();
  }

  ActionResult box(Pizza p) {
    if (p.stage != PizzaStage.cutting) return const ActionResult.refused('Bake it first');
    if (!p.isFullyCut) return const ActionResult.refused('Cut the slices first');
    p.stage = PizzaStage.boxed;
    p.revision++;
    return const ActionResult.done();
  }

  ActionResult discard(Pizza p) {
    if (p.stage != PizzaStage.assembling && p.stage != PizzaStage.cutting && p.stage != PizzaStage.boxed) {
      return const ActionResult.refused('Take it out of the oven first');
    }
    p.stage = PizzaStage.discarded;
    return const ActionResult.done();
  }
}
