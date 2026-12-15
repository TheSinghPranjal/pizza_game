import 'dart:math';

import '../../ingredients/domain/game_catalog.dart';
import '../../ingredients/domain/ingredient.dart';
import 'level_config.dart';
import 'reward_manager.dart';

/// Finds levels and checks that each one can be played with what is unlocked.
class LevelManager {
  const LevelManager(this._catalog);

  final GameCatalog _catalog;

  /// Returns every problem found; an empty list means the level is sound.
  List<String> validate(LevelConfig l) {
    final p = <String>[];
    if (l.orders.isEmpty) p.add('no orders');
    if (l.ovens < 1 || l.ovens > 3) p.add('bad oven count');
    if (l.maxWaiting < 1 || l.maxWaiting > 4) p.add('bad waiting count');
    if (l.patienceMs < 60000) p.add('patience too short');
    final need = <String, int>{'dough': l.orders.length};
    var last = 0, value = 0;
    for (final (i, o) in l.orders.indexed) {
      if (o.arrivalMs < last) p.add('order $i arrives out of sequence');
      last = o.arrivalMs;
      value += o.value;
      final recipe = _catalog.recipes[o.recipeId], guest = _catalog.customers[o.customerId];
      if (recipe == null || recipe.unlockLevel > l.unlockDay) p.add('order $i: recipe ${o.recipeId} is locked');
      if (guest == null || guest.unlockLevel > l.unlockDay) p.add('order $i: guest ${o.customerId} is locked');
      if (!const {4, 6, 8, 10}.contains(o.sliceCount)) p.add('order $i: ${o.sliceCount} slices');
      for (final id in o.ingredientIds) {
        final ing = _catalog.ingredients[id];
        if (ing == null || ing.unlockLevel > l.unlockDay) p.add('order $i: $id is locked');
        if (!l.ingredients.contains(id)) p.add('order $i: $id is not on the shelf');
        if (ing != null && !l.stations.contains(ing.prep.station)) p.add('order $i: no ${ing.prep.station.name} station');
      }
      final price = RewardManager.orderValue(size: o.size, sauceId: o.sauceId, bake: o.bake, toppings: o.toppings);
      if (price != o.value) p.add('order $i: value ${o.value} should be $price');
      need[o.sauceId] = (need[o.sauceId] ?? 0) + 1;
      need[o.cheeseId] = (need[o.cheeseId] ?? 0) + o.cheeseCount;
      for (final t in o.toppings) {
        if (t.count < 1) p.add('order $i: empty topping');
        need[t.id] = (need[t.id] ?? 0) + t.count;
      }
    }
    for (final e in need.entries) {
      final ing = _catalog.ingredients[e.key];
      if (ing == null) continue;
      final supply = (l.preparedStock[e.key] ?? 0) + (l.rawStock[e.key] ?? 0) * ing.prep.outputQuantity;
      if (supply < e.value) p.add('${e.key}: needs ${e.value}, has $supply');
    }
    for (final s in const [StationId.dough, StationId.oven, StationId.cutting]) {
      if (!l.stations.contains(s)) p.add('no ${s.name} station');
    }
    if (l.targetCoins > value * .7) p.add('target ${l.targetCoins} is too high for $value');
    if (!(l.targetCoins <= l.twoStarCoins && l.twoStarCoins <= l.threeStarCoins)) p.add('star targets out of order');
    if (l.objective?.type == ObjectiveType.perfect && l.objective!.value > l.orders.length) p.add('objective impossible');
    return p;
  }

  LevelConfig day(int number) => _catalog.day(max(1, min(number, _catalog.levels.length)));

  List<String> newIngredients(int day) => [
    for (final i in _catalog.ingredients.values)
      if (i.unlockLevel == day) i.id,
  ];
}
