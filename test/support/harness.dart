import 'dart:io';

import 'package:pizza_game/features/ingredients/data/asset_catalog_repository.dart';
import 'package:pizza_game/features/ingredients/domain/game_catalog.dart';
import 'package:pizza_game/features/ingredients/domain/ingredient.dart';
import 'package:pizza_game/features/orders/domain/order.dart';
import 'package:pizza_game/features/pizza_builder/domain/pizza.dart';
import 'package:pizza_game/features/progression/domain/level_config.dart';
import 'package:pizza_game/features/restaurant/domain/game_session.dart';
import 'package:pizza_game/features/restaurant/domain/restaurant_game_controller.dart';
import 'package:pizza_game/features/upgrades/domain/upgrade.dart';

GameCatalog? _cached;

Future<GameCatalog> loadCatalog() async => _cached ??= await AssetCatalogRepository((p) => File(p).readAsString()).load();

RestaurantGameController newGame(
  GameCatalog c,
  LevelConfig level, {
  GameMode mode = GameMode.story,
  Map<String, int> upgrades = const {},
  int? timeLimitMs,
  String runId = 'run',
  int day = 100,
}) => RestaurantGameController(
  c,
  GameSession(runId: runId, mode: mode, level: level, effects: UpgradeEffects.resolve(c.upgrades, upgrades), timeLimitMs: timeLimitMs),
  day: day,
);

/// Steps the clock in frame-sized ticks.
void wait(RestaurantGameController g, int ms) {
  for (var left = ms; left > 0; left -= 50) {
    g.tick(left < 50 ? left : 50);
  }
}

/// Lets guests in until [n] are waiting, then takes every order.
void seat(RestaurantGameController g, [int n = 1]) {
  for (var i = 0; i < 4000 && g.session.openOrders.length < n; i++) {
    g.tick(50);
  }
  for (final o in g.session.openOrders.toList()) {
    g.acceptOrder(o.id);
  }
}

void makeDough(RestaurantGameController g, [PizzaSize size = PizzaSize.medium, CrustType crust = CrustType.regular]) {
  g.takeDough();
  g.setCrust(crust);
  while (g.session.dough!.size != size) {
    g.rollDough(.2, .2);
  }
  g.confirmDough();
}

void spreadAll(RestaurantGameController g, String sauce) {
  for (var y = -.8; y <= .81; y += .2) {
    for (var x = -.8; x <= .81; x += .2) {
      g.spreadSauce(sauce, x, y);
    }
  }
}

/// Gives plenty of everything, so a test can focus on one thing.
void stockUp(RestaurantGameController g) {
  for (final id in g.session.level.ingredients) {
    g.session.prepared[id] = 60;
    g.session.raw[id] = 20;
  }
}

/// Makes the active order's pizza exactly as requested and returns it, boxed.
Pizza cookActive(RestaurantGameController g) {
  final o = g.session.activeOrder!.spec;
  makeDough(g, o.size, o.crust);
  g.placeBase(g.session.doughRack.last.id);
  spreadAll(g, o.sauceId);
  for (final id in {o.cheeseId, ...o.toppings.map((t) => t.id)}) {
    while (g.autoPlace(id).ok) {}
  }
  g.sendToOven();
  final p = g.session.activePizza!;
  while (g.oven.taskFor(p.id)!.status.name != 'ready') {
    g.tick(50);
  }
  g.removeFromOven(p.id);
  g.planSlices(o.sliceCount);
  while (!p.isFullyCut) {
    g.cutPizza();
  }
  g.boxPizza();
  return p;
}

void finishPrep(RestaurantGameController g, String id) {
  g.startPreparation(id);
  final station = g.catalog.ingredient(id).prep.station;
  for (var i = 0; i < 4000; i++) {
    final t = g.preparation.current(station);
    if (t == null) return;
    switch (t.step.type) {
      case StepType.chop:
        g.chop(station);
      case StepType.grate:
        g.grate(1);
      case StepType.stir:
        g.stir(1);
      case StepType.add:
        g.addSauceItem(t.step.items.firstWhere((e) => !t.addedItems.contains(e)));
      default:
        g.tick(50);
        g.collect(station);
    }
  }
  throw StateError('never finished $id');
}
