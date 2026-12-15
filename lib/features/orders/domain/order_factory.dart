import 'dart:math';

import '../../ingredients/domain/game_catalog.dart';
import '../../ingredients/domain/ingredient.dart';
import '../../progression/domain/level_config.dart';
import '../../progression/domain/reward_manager.dart';
import '../../restaurant/domain/game_session.dart';
import 'order.dart';

/// Orders for Relaxed, Time Challenge and Free Cooking, using only what is unlocked.
class OrderFactory {
  OrderFactory(this._catalog);

  final GameCatalog _catalog;

  List<Recipe> menu(int day, int kitchenLevel) => [
    for (final r in _catalog.recipes.values)
      if (r.ingredientIds.every((i) => _catalog.ingredient(i).unlockLevel <= day) && (r.signature == 0 ? r.unlockLevel <= day : r.signature <= kitchenLevel)) r,
  ];

  OrderSpec next(Random rnd, int day, int kitchenLevel, {int arrivalMs = 0, bool free = false, String? avoidCustomer}) {
    final guests = [
      for (final c in _catalog.customers.values)
        if (c.unlockLevel <= day && c.id != avoidCustomer) c.id,
    ];
    final customer = guests.isEmpty ? _catalog.customers.keys.first : guests[rnd.nextInt(guests.length)];
    final options = menu(day, kitchenLevel);
    final r = free ? _catalog.recipe('classic_cheese') : options[rnd.nextInt(options.length)];
    final size = day < 8 || free ? PizzaSize.medium : PizzaSize.values[rnd.nextInt(3)];
    final crust = day < 9 || free ? CrustType.regular : CrustType.values[rnd.nextInt(3)];
    const factor = [.8, 1.0, 1.25];
    final tops = [for (final t in r.toppings) ToppingRequirement(t.id, max(2, (t.count * factor[size.index] + .5).floor()))];
    return OrderSpec(
      customerId: customer,
      recipeId: r.id,
      size: size,
      crust: crust,
      sauceId: r.sauce,
      cheeseId: r.cheese,
      cheeseCount: 3 + size.index,
      toppings: tops,
      bake: BakePreference.perfect,
      sliceCount: 4 + size.index * 2,
      note: free ? 'Surprise me!' : '',
      arrivalMs: arrivalMs,
      isFree: free,
      value: RewardManager.orderValue(size: size, sauceId: r.sauce, bake: BakePreference.perfect, toppings: tops),
    );
  }

  /// A day-shaped config for the modes that have no curated level.
  LevelConfig levelFor(GameMode mode, {required int day, required int kitchenLevel, required int seed, int orders = 5}) {
    final free = mode == GameMode.freeCooking, timed = mode == GameMode.timeChallenge, rnd = Random(seed);
    final specs = <OrderSpec>[];
    for (var i = 0; i < (timed ? orders : 1); i++) {
      specs.add(next(rnd, day, kitchenLevel, arrivalMs: 1200 + i * 9000, free: free, avoidCustomer: specs.lastOrNull?.customerId));
    }
    final ids = free
        ? {
            for (final i in _catalog.ingredients.values)
              if (i.unlockLevel <= day || _starter.contains(i.id)) i.id,
          }
        : {'dough', for (final r in timed ? specs.map((s) => _catalog.recipe(s.recipeId)) : menu(day, kitchenLevel)) ...r.ingredientIds};
    final ingredients = [
      for (final i in _catalog.ingredients.values)
        if (ids.contains(i.id)) i,
    ];
    return LevelConfig(
      id: mode.name,
      number: 0,
      name: const {GameMode.relaxed: 'Relaxed Kitchen', GameMode.timeChallenge: 'Time Challenge', GameMode.freeCooking: 'Free Cooking'}[mode] ?? mode.name,
      focus: free
          ? 'Invent any pizza you like'
          : timed
          ? 'Serve $orders orders before time runs out'
          : 'No clock. Cook at your own pace',
      unlockDay: 1,
      ovens: 1,
      maxWaiting: free
          ? 1
          : timed
          ? 3
          : 2,
      patienceMs: 0,
      // For Time Challenge the target is a number of orders.
      targetCoins: timed ? orders : 0,
      twoStarCoins: 0,
      threeStarCoins: 0,
      ingredients: [for (final i in ingredients) i.id],
      stations: {StationId.oven, StationId.cutting, for (final i in ingredients) i.prep.station},
      rawStock: {for (final i in ingredients) i.id: i.isDough ? 12 : 8},
      preparedStock: {
        for (final i in ingredients)
          if (free && !i.isDough) i.id: i.isSauce ? 4 : 16,
      },
      orders: specs,
    );
  }

  /// Free Cooking always has something to play with, even on day one.
  static const _starter = {'dough', 'tomato_sauce', 'pesto', 'mozzarella', 'tomato', 'basil', 'pepperoni', 'mushroom', 'olive', 'capsicum'};
}
