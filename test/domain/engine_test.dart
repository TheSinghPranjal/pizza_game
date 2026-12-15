import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pizza_game/features/customers/domain/customer.dart';
import 'package:pizza_game/features/ingredients/domain/game_catalog.dart';
import 'package:pizza_game/features/ingredients/domain/ingredient.dart';
import 'package:pizza_game/features/ingredients/domain/ingredient_inventory_service.dart';
import 'package:pizza_game/features/kitchen/domain/kitchen_task.dart';
import 'package:pizza_game/features/kitchen/domain/kitchen_task_manager.dart';
import 'package:pizza_game/features/orders/domain/order.dart';
import 'package:pizza_game/features/orders/domain/order_factory.dart';
import 'package:pizza_game/features/orders/domain/recipe_matcher.dart';
import 'package:pizza_game/features/oven/domain/oven_manager.dart';
import 'package:pizza_game/features/pizza_builder/domain/pizza.dart';
import 'package:pizza_game/features/progression/domain/progress_manager.dart';
import 'package:pizza_game/features/progression/domain/reward_manager.dart';
import 'package:pizza_game/features/restaurant/data/save_game_manager.dart';
import 'package:pizza_game/features/restaurant/domain/game_event.dart';
import 'package:pizza_game/features/restaurant/domain/game_session.dart';

import '../support/harness.dart';

KitchenTask timed(String id, String station, int ms, {int at = 0}) => KitchenTask(
  taskId: id,
  stationKey: station,
  station: StationId.sauce,
  taskType: TaskType.preparation,
  startedAt: at,
  steps: [PrepStep(StepType.simmer, durationMs: ms)],
);

void main() {
  late GameCatalog c;
  setUpAll(() async => c = await loadCatalog());

  group('customers', () {
    test('arrive, create an order, and wait together up to the limit', () {
      final g = newGame(c, c.day(80));
      seat(g, 4);
      expect(g.session.openOrders.length, 4);
      expect({for (final o in g.session.orders) o.id}.length, 4);
      wait(g, 20000);
      expect(g.customers.present.length, 4, reason: 'never more than maxWaiting');
    });

    test('orders can be switched and each keeps its own pizza', () {
      final g = newGame(c, c.day(40));
      stockUp(g);
      seat(g, 2);
      final [a, b] = g.session.openOrders.toList();
      g.selectOrder(a.id);
      makeDough(g);
      g.placeBase(g.session.doughRack.single.id);
      final pa = g.session.activePizza;
      g.selectOrder(b.id);
      expect(g.session.activePizza, isNull);
      makeDough(g, PizzaSize.small);
      g.placeBase(g.session.doughRack.single.id);
      expect(g.session.activePizza!.orderId, b.id);
      g.selectOrder(a.id);
      expect(g.session.activePizza, same(pa));
    });

    test('a guest who runs out of patience leaves and frees the oven', () {
      final g = newGame(c, c.day(30));
      stockUp(g);
      seat(g);
      final o = g.session.activeOrder!;
      makeDough(g);
      g.placeBase(g.session.doughRack.single.id);
      spreadAll(g, 'tomato_sauce');
      expect(g.sendToOven().ok, isTrue);
      o.patienceLeftMs = 10;
      g.tick(50);
      expect(o.status, OrderStatus.departed);
      expect(g.session.lost, 1);
      expect(g.oven.taskAt(0, 0), isNull);
    });

    test('relaxed guests never leave, and a boxed pizza stops the wait', () {
      final l = OrderFactory(c).levelFor(GameMode.relaxed, day: 20, kitchenLevel: 0, seed: 3);
      final g = newGame(c, l, mode: GameMode.relaxed, day: 20);
      wait(g, 30 * 60 * 1000);
      expect(g.session.lost, 0);
      final h = newGame(c, c.day(1));
      seat(h);
      cookActive(h);
      final left = h.session.activeOrder!.patienceLeftMs;
      wait(h, 10000);
      expect(h.session.activeOrder!.patienceLeftMs, left);
    });
  });

  group('order matching', () {
    Pizza exact(OrderSpec o) {
      final p =
          Pizza(
              id: 'p',
              orderId: 'o',
              size: o.size,
              crust: o.crust,
              shapeQuality: 1,
              sauceId: o.sauceId,
              sauceCells: {...Pizza.sauceArea},
              stage: PizzaStage.boxed,
            )
            ..bakeLevel = OvenManager.readyLevel(o.bake)
            ..plannedSlices = o.sliceCount
            ..cuts = o.sliceCount ~/ 2;
      var n = 0;
      void put(String id, int count, PizzaHalf h) {
        for (var i = 0; i < count; i++) {
          p.placements.add(
            Placement(
              n++,
              id,
              h == PizzaHalf.left
                  ? -.4
                  : h == PizzaHalf.right
                  ? .4
                  : (i.isEven ? .3 : -.3),
              .1,
              0,
            ),
          );
        }
      }

      put(o.cheeseId, o.cheeseCount, PizzaHalf.whole);
      for (final t in o.toppings) {
        put(t.id, t.count, t.half);
      }
      return p;
    }

    const m = RecipeMatcher();

    test('an exact pizza scores full marks for every order in the game', () {
      for (final l in c.levels) {
        for (final o in l.orders) {
          final r = m.match(exact(o), o);
          expect(r.accuracy, closeTo(1, 1e-9), reason: '${l.id} ${r.issues}');
        }
      }
    });

    test('each kind of mistake is named and costs accuracy', () {
      final o = c.day(23).orders.firstWhere((o) => o.toppings.length >= 2);
      final id = o.toppings.first.id;
      void check(MatchIssue issue, void Function(Pizza) spoil, [OrderSpec? spec]) {
        final p = exact(spec ?? o);
        spoil(p);
        final r = m.match(p, spec ?? o);
        expect(r.issues, contains(issue));
        expect(r.accuracy, lessThan(.99));
      }

      check(MatchIssue.missingTopping, (p) => p.placements.removeWhere((q) => q.ingredientId == id));
      check(MatchIssue.extraTopping, (p) => p.placements.add(Placement(99, 'shrimp', 0, 0, 0)));
      check(MatchIssue.cheese, (p) => p.placements.removeWhere((q) => q.ingredientId == o.cheeseId));
      check(MatchIssue.bake, (p) => p.bakeLevel = 3);
      check(MatchIssue.slices, (p) => p.cuts = p.cuts == 2 ? 3 : 2);
      check(MatchIssue.sauce, (p) => p.sauceId = 'pesto');
      final wrongSize = exact(o), other = OrderSpec.fromJson(o.toJson()..['size'] = o.size == PizzaSize.small ? 'large' : 'small');
      expect(m.match(wrongSize, other).issues, contains(MatchIssue.size));
    });

    test('half-and-half toppings must be on their own half', () {
      final o = c.levels.expand((l) => l.orders).firstWhere((o) => o.isHalfAndHalf);
      final p = exact(o);
      for (final q in p.placements) {
        q.x = -q.x;
      }
      expect(m.match(p, o).issues, contains(MatchIssue.wrongHalf));
    });
  });

  group('inventory', () {
    test('consumption is all or nothing and never negative', () {
      final raw = {'tomato': 1}, ready = {'tomato': 3};
      final inv = IngredientInventoryService(c, raw, ready);
      expect(inv.consumePrepared('tomato', 4), isFalse);
      expect(inv.prepared('tomato'), 3);
      expect(inv.isLow('tomato'), isTrue);
      expect(inv.convert('tomato', rawCost: 1, output: 10), isTrue);
      expect((inv.raw('tomato'), inv.prepared('tomato')), (0, 13));
      expect(inv.convert('tomato', rawCost: 1, output: 10), isFalse);
      expect(inv.prepared('tomato'), 13);
    });

    test('raw cheese is kept until grating is finished; cancelling loses nothing', () {
      final g = newGame(c, c.day(3));
      final raw = g.inventory.raw('mozzarella'), ready = g.inventory.prepared('mozzarella');
      g.startPreparation('mozzarella');
      g.grate(3);
      expect(g.inventory.raw('mozzarella'), raw);
      g.cancelPreparation(StationId.cheese);
      expect(g.inventory.raw('mozzarella'), raw);
      finishPrep(g, 'mozzarella');
      expect((g.inventory.raw('mozzarella'), g.inventory.prepared('mozzarella')), (raw - 1, ready + 10));
    });

    test('undo and remove give the piece back', () {
      final g = newGame(c, c.day(4));
      stockUp(g);
      seat(g);
      makeDough(g);
      g.placeBase(g.session.doughRack.single.id);
      spreadAll(g, 'tomato_sauce');
      expect(g.inventory.prepared('tomato_sauce'), 59);
      g.placeIngredient('tomato', .2, .2);
      g.placeIngredient('basil', -.2, .2);
      g.removePlacement(g.session.activePizza!.placements.first.id);
      expect(g.inventory.prepared('tomato'), 60);
      g.undo();
      g.undo();
      expect(g.session.activePizza!.sauceId, isNull);
      expect((g.inventory.prepared('basil'), g.inventory.prepared('tomato_sauce')), (60, 60));
    });

    test('deliveries arrive once, even with no coins', () {
      final g = newGame(c, c.day(4));
      final before = g.inventory.raw('tomato');
      expect(g.restock('tomato').ok, isTrue);
      expect(g.restock('tomato').ok, isFalse);
      wait(g, 60000);
      expect(g.inventory.raw('tomato'), before + 3);
      expect(g.session.purse, greaterThanOrEqualTo(0));
    });
  });

  group('parallel tasks', () {
    test('baking, simmering, chopping and grating progress independently', () {
      final g = newGame(c, c.day(30));
      stockUp(g);
      g.session.prepared.updateAll((k, v) => 8);
      g.session.prepared['tomato_sauce'] = 2;
      seat(g, 2);
      makeDough(g);
      g.placeBase(g.session.doughRack.single.id);
      spreadAll(g, 'tomato_sauce');
      g.sendToOven();
      g.startPreparation('tomato_sauce');
      for (final i in ['tomato', 'garlic', 'basil']) {
        g.addSauceItem(i);
      }
      g.stir(4);
      final veg = c.day(30).ingredients.firstWhere((i) => c.ingredient(i).prep.station == StationId.vegetable);
      g.startPreparation(veg);
      g.chop(StationId.vegetable);
      g.startPreparation('mozzarella');
      g.grate(2);
      expect(g.tasks.open.length, 4);
      expect(g.session.maxParallel, greaterThanOrEqualTo(4));
      final chop = g.preparation.current(StationId.vegetable)!, before = chop.progress(g.now);
      wait(g, 8000);
      expect(g.preparation.current(StationId.sauce)!.status, TaskStatus.ready);
      expect(g.oven.bakeLevel(g.session.activePizza!), greaterThan(.5));
      expect(chop.progress(g.now), before, reason: 'hand work does not advance with the clock');
    });

    test('several tasks finish in one large tick, in due order, once each', () {
      final tasks = <KitchenTask>[], m = KitchenTaskManager(tasks);
      m
        ..start(timed('slow', 'a', 900))
        ..start(timed('fast', 'b', 300))
        ..start(timed('later', 'c', 5000));
      expect([for (final t in m.tick(1000)) t.taskId], ['fast', 'slow']);
      expect(m.tick(1000), isEmpty);
      final t = m.byId('fast')!;
      expect(t.completionTimestamp, 300);
      expect(m.complete(t), isTrue);
      expect(m.complete(t), isFalse);
    });

    test('a busy station refuses a second task; pause holds progress', () {
      final m = KitchenTaskManager([]), t = timed('t', 'a', 1000);
      expect(m.start(t), isTrue);
      expect(m.start(timed('u', 'a', 10)), isFalse);
      m.tick(400);
      m.pause(t, 400);
      expect(m.tick(9000), isEmpty);
      expect(t.progress(9000), closeTo(.4, 1e-9));
      m.resume(t, 9000);
      expect(m.tick(9599), isEmpty);
      expect(m.tick(9600), [t]);
    });

    test('collecting twice pays once', () {
      final g = newGame(c, c.day(6));
      final t = KitchenTask(
        taskId: 'x',
        stationKey: 'sauce',
        station: StationId.sauce,
        taskType: TaskType.preparation,
        ingredientId: 'tomato_sauce',
        steps: const [PrepStep(StepType.simmer, durationMs: 10)],
        outputQuantity: 4,
        startedAt: 0,
      );
      g.session.tasks.add(t);
      g.tick(50);
      final before = g.inventory.prepared('tomato_sauce');
      expect(g.collect(StationId.sauce).ok, isTrue);
      expect(g.collect(StationId.sauce).ok, isFalse);
      expect(g.preparation.collect(t).ok, isFalse);
      expect(g.inventory.prepared('tomato_sauce'), before + 4);
    });

    test('time away finishes tasks but burns nothing and loses nobody', () {
      final g = newGame(c, c.day(30));
      stockUp(g);
      seat(g);
      makeDough(g);
      g.placeBase(g.session.doughRack.single.id);
      spreadAll(g, 'tomato_sauce');
      g.sendToOven();
      final p = g.session.activePizza!, patience = g.session.activeOrder!.patienceLeftMs;
      g.returnFromAway(60 * 60 * 1000);
      g.tick(16);
      expect(g.oven.taskFor(p.id)!.status, TaskStatus.ready);
      expect(OvenManager.zoneOf(g.oven.bakeLevel(p)).index - 1, g.session.activeOrder!.spec.bake.index);
      expect(g.session.activeOrder!.patienceLeftMs, closeTo(patience, 20));
    });

    test('nothing moves while paused', () {
      final g = newGame(c, c.day(30));
      seat(g);
      g.setPaused(true);
      final at = g.now;
      g.tick(5000);
      g.returnFromAway(5000);
      expect(g.now, at);
      expect(g.startPreparation('tomato').ok, isFalse);
    });
  });

  group('pizza', () {
    test('dough size follows rolling; a toss evens the shape', () {
      final g = newGame(c, c.day(8));
      g.takeDough();
      expect(g.confirmDough().ok, isFalse);
      for (var i = 0; i < 30; i++) {
        g.rollDough(.4, 0);
      }
      final d = g.session.dough!;
      expect(d.sx, greaterThan(d.sy));
      final uneven = d.shapeQuality;
      g.tossDough();
      expect(d.shapeQuality, greaterThan(uneven));
      expect(g.confirmDough().ok, isTrue);
      expect(g.session.doughRack.length, 1);
    });

    test('a second sauce is refused and coverage grows', () {
      final g = newGame(c, c.day(40));
      stockUp(g);
      g.session.prepared['pesto'] = 3;
      seat(g);
      makeDough(g);
      g.placeBase(g.session.doughRack.single.id);
      g.spreadSauce('tomato_sauce', 0, 0);
      final some = g.session.activePizza!.sauceCoverage;
      expect(g.spreadSauce('pesto', .5, 0).ok, isFalse);
      spreadAll(g, 'tomato_sauce');
      expect(g.session.activePizza!.sauceCoverage, greaterThan(some));
      expect(g.session.activePizza!.sauceCoverage, greaterThan(.95));
      expect(g.inventory.prepared('pesto'), 3);
    });

    test('helper placement fills the right halves and then stops', () {
      final l = c.levels.firstWhere((l) => l.orders.first.isHalfAndHalf);
      final g = newGame(c, l);
      stockUp(g);
      seat(g);
      final spec = g.session.activeOrder!.spec, p = cookActive(g);
      final r = const RecipeMatcher().match(p, spec);
      expect(r.issues, isEmpty);
      expect(p.placements.length, spec.cheeseCount + spec.toppings.fold<int>(0, (s, t) => s + t.count));
    });

    test('raw pizzas stay in; baking passes through every zone; the queue refills the slot', () {
      final g = newGame(c, c.day(40));
      stockUp(g);
      seat(g, 2);
      final ids = [for (final o in g.session.openOrders) o.id], pizzas = <Pizza>[];
      for (final id in ids) {
        g.selectOrder(id);
        makeDough(g);
        g.placeBase(g.session.doughRack.single.id);
        g.spreadSauce(g.session.activeOrder!.spec.sauceId, 0, 0);
        g.sendToOven();
        pizzas.add(g.session.activePizza!);
      }
      expect([pizzas[0].stage, pizzas[1].stage], [PizzaStage.baking, PizzaStage.waitingForOven]);
      expect(g.removeFromOven(pizzas[0].id).ok, isFalse);
      final seen = <BakeZone>{};
      for (var i = 0; i < 900; i++) {
        seen.add(OvenManager.zoneOf(g.oven.bakeLevel(pizzas[0])));
        g.tick(50);
      }
      expect(seen, BakeZone.values.toSet());
      expect(g.removeFromOven(pizzas[0].id).ok, isTrue);
      expect(g.session.burnt, 1);
      expect(pizzas[1].stage, PizzaStage.baking);
      expect(g.oven.bakeLevel(pizzas[1]), 0);
    });

    test('a pizza is served only when boxed, only to its owner, and only once', () {
      final g = newGame(c, c.day(40));
      stockUp(g);
      seat(g, 2);
      final [a, b] = g.session.openOrders.toList();
      g.selectOrder(a.id);
      final p = cookActive(g);
      expect(g.servePizza(p.id, b.id).ok, isFalse);
      expect(g.session.served, 0);
      expect(g.servePizza(p.id, a.id).ok, isTrue);
      final coins = g.session.coins;
      expect(g.lastOutcome!.isPerfect, isTrue);
      expect(a.satisfaction, greaterThan(.85));
      expect(g.servePizza(p.id, a.id).ok, isFalse);
      expect(g.session.coins, coins);
      expect(g.drainEvents().where((e) => e.type == GameEventType.customerServed).length, 1);
    });
  });

  group('progress', () {
    const progress = ProgressManager();
    DayResult result(String run, int day, int stars) => DayResult(
      runId: run,
      mode: GameMode.story,
      number: day,
      stars: stars,
      coins: 50,
      tips: 10,
      objectiveMet: false,
      objectiveReward: 0,
      payout: 60,
      xp: 40,
      reputation: 2,
      served: 3,
      lost: 0,
      perfect: 1,
    );

    test('a day pays once and unlocks the next; a failed day unlocks nothing', () {
      final p = PlayerProgress();
      expect(progress.claim(p, result('a', 1, 2)), isTrue);
      expect(progress.claim(p, result('a', 1, 2)), isFalse);
      expect((p.coins, p.highestDay, p.stars[1]), (60, 2, 2));
      progress.claim(p, result('b', 2, 0));
      expect(p.highestDay, 2);
      progress.claim(p, result('c', 1, 1));
      expect(p.stars[1], 2, reason: 'best result is kept');
    });

    test('upgrades cost coins and change the kitchen', () {
      final p = PlayerProgress(coins: 1000, highestDay: 30), grater = c.upgrades.firstWhere((u) => u.id == 'grater');
      expect(progress.buy(p, grater).ok, isTrue);
      expect(p.coins, 930);
      final g = newGame(c, c.day(3), upgrades: p.upgrades), before = g.inventory.prepared('mozzarella');
      finishPrep(g, 'mozzarella');
      expect(g.inventory.prepared('mozzarella'), before + 13);
      final two = newGame(c, c.day(3), upgrades: {'oven_slots': 1, 'oven_count': 1});
      expect((two.oven.ovenCount, two.oven.slotsPerOven), (2, 2));
      expect(progress.buy(PlayerProgress(), grater).ok, isFalse);
    });

    test('a half-finished day survives a save and restore exactly', () async {
      final g = newGame(c, c.day(60));
      stockUp(g);
      seat(g, 3);
      makeDough(g);
      g.placeBase(g.session.doughRack.single.id);
      spreadAll(g, g.session.activeOrder!.spec.sauceId);
      g.placeIngredient('mozzarella', .1, .1);
      g.sendToOven();
      g.takeDough();
      g.rollDough(.5, .4);
      g.startPreparation('mozzarella');
      g.session.prepared['mozzarella'] = 3;
      g.startPreparation('mozzarella');
      g.grate(2);
      wait(g, 3000);
      final store = MemoryStore(), save = SaveGameManager(store);
      await save.saveSession(g.session);
      final back = save.loadSession()!.session;
      expect(jsonEncode(back.toJson()), jsonEncode(g.session.toJson()));
      final h = newGame(c, c.day(60));
      expect(h.session.runId, 'run');
      store.data['session'] = '{"version":1,"body":{"broken":true}}';
      expect(save.loadSession(), isNull, reason: 'damaged saves are dropped');
    });

    test('progress and settings round-trip', () async {
      final save = SaveGameManager(MemoryStore()),
          p = PlayerProgress(coins: 5, highestDay: 12, stars: {1: 3}, upgrades: {'knife': 2}, tutorialSteps: {'a'}, claimedRuns: ['x']);
      await save.saveProgress(p);
      expect(jsonEncode(save.loadProgress().toJson()), jsonEncode(p.toJson()));
    });
  });

  test('rewards weigh the pizza above the wait', () {
    const r = RewardManager(), guest = Personality(PersonalityType.regular, 1, 1, 1);
    final slowButRight = r.satisfaction(accuracy: 1, quality: 1, patience: 0, guest: guest);
    final fastButWrong = r.satisfaction(accuracy: .5, quality: .7, patience: 1, guest: guest);
    expect(slowButRight, greaterThan(fastButWrong));
  });

  test('time challenge ends at the limit and generated menus use unlocked items only', () {
    final f = OrderFactory(c);
    for (final day in [1, 5, 12, 30, 70]) {
      final l = f.levelFor(GameMode.timeChallenge, day: day, kitchenLevel: 0, seed: day, orders: 8);
      for (final o in l.orders) {
        expect(o.ingredientIds.every((i) => c.ingredient(i).unlockLevel <= day && l.ingredients.contains(i)), isTrue);
      }
    }
    final g = newGame(c, f.levelFor(GameMode.timeChallenge, day: 12, kitchenLevel: 0, seed: 1), mode: GameMode.timeChallenge, timeLimitMs: 60000);
    wait(g, 61000);
    expect(g.session.finished, isTrue);
    expect(g.result.stars, 0);
  });

  test('domain code never imports Flutter', () {
    final bad = [
      for (final f in Directory('lib/features').listSync(recursive: true).whereType<File>())
        if (f.path.contains('/domain/') && f.readAsStringSync().contains('package:flutter')) f.path,
    ];
    expect(bad, isEmpty);
  });

  test('every asset named by the data exists', () {
    final paths = <String>[
      for (final i in c.ingredients.values) ...[i.rawAsset, if (!i.isDough) i.bowlAsset, ?i.preparedAsset, ?i.cookedAsset],
      for (final i in c.ingredients.values)
        for (final s in i.prep.steps)
          for (final x in s.items) 'assets/images/ingredients/raw/$x.webp',
      for (final p in c.customers.keys)
        for (final m in ['neutral', 'happy', 'worried', 'eating']) 'assets/images/characters/${p}_$m.webp',
      for (final u in c.upgrades) 'assets/images/icons/${u.icon}.webp',
    ];
    expect([
      for (final p in paths)
        if (!File(p).existsSync()) p,
    ], isEmpty);
  });
}
