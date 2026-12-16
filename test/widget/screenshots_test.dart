@Tags(['shots'])
library;

import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pizza_game/app/providers.dart';
import 'package:pizza_game/app/router.dart';
import 'package:pizza_game/features/restaurant/presentation/kitchen_shared.dart';
import 'package:pizza_game/features/ingredients/domain/ingredient.dart';
import 'package:pizza_game/features/update/domain/update_rule.dart';

import '../support/app_harness.dart';
import '../support/harness.dart' as h;

/// Renders screens to PNG for visual review: SHOTS=/some/dir flutter test --tags shots
/// Add LOOK=dark for the night colours.
void main() {
  final dir = Platform.environment['SHOTS'];
  final skip = dir == null;
  if (Platform.environment['LOOK'] == 'dark') {
    setUp(() => TestWidgetsFlutterBinding.instance.platformDispatcher.platformBrightnessTestValue = Brightness.dark);
  }

  testWidgets('settings and update', skip: skip, (t) async {
    final app = await launch(t);
    await t.tap(find.bySemanticsLabel('Settings'));
    await app.settle();
    await app.snap('$dir/settings.png');
    await app.close();
    const rule = UpdateRule(minVersion: '9.0.0', storeUrl: 'https://example.com/app');
    final old = await launch(t, overrides: [updateProvider.overrideWith(() => _Blocked(rule))]);
    await old.snap('$dir/update.png');
    await old.close();
  });

  testWidgets('menus', skip: skip, (t) async {
    final app = await launch(t, progress: veteran(24));
    await app.snap('$dir/home.png');
    for (final p in ['map', 'upgrades', 'challenges']) {
      app.container.read(routerProvider).go('/$p');
      await app.settle();
      await app.snap('$dir/$p.png');
    }
    await app.close();
  });

  testWidgets('tutorial', skip: skip, (t) async {
    final app = await launch(t);
    await app.goDay(1);
    h.wait(app.container.read(gameProvider)!.game, 2500);
    await app.settle(30);
    await app.snap('$dir/tutorial1.png');
    h.seat(app.container.read(gameProvider)!.game);
    app.game.act((g) => g.takeDough());
    app.game.act((g) => g.rollDough(5, 4));
    await app.settle(20);
    await app.snap('$dir/tutorial2.png');
    await app.close();
  });

  for (final (name, size) in [('wide', phoneWide), ('169', phone169), ('tablet', tablet43)]) {
    testWidgets('kitchen $name', skip: skip, (t) async {
      final app = await launch(t, size: size, progress: veteran());
      await app.goDay(73);
      final g = app.container.read(gameProvider)!.game;
      h.stockUp(g);
      h.seat(g, 4);
      final ids = [for (final o in g.session.openOrders) o.id];
      app.game.act((g) => g.selectOrder(ids[0]));
      h.makeDough(g, g.session.activeOrder!.spec.size, g.session.activeOrder!.spec.crust);
      g.placeBase(g.session.doughRack.last.id);
      h.spreadAll(g, g.session.activeOrder!.spec.sauceId);
      for (final i in {g.session.activeOrder!.spec.cheeseId, ...g.session.activeOrder!.spec.toppings.map((t) => t.id)}) {
        while (g.autoPlace(i).ok) {}
      }
      g.sendToOven();
      g.selectOrder(ids[1]);
      h.makeDough(g, g.session.activeOrder!.spec.size, g.session.activeOrder!.spec.crust);
      g.placeBase(g.session.doughRack.last.id);
      h.spreadAll(g, g.session.activeOrder!.spec.sauceId);
      for (final i in {g.session.activeOrder!.spec.cheeseId, ...g.session.activeOrder!.spec.toppings.map((t) => t.id).take(1)}) {
        while (g.autoPlace(i).ok) {}
      }
      g.session.prepared['tomato_sauce'] = 1;
      g.session.prepared['onion'] = 0;
      final veg = g.session.level.ingredients.firstWhere((i) => g.catalog.ingredient(i).prep.station == StationId.vegetable);
      g.session.prepared[veg] = 3;
      g.startPreparation(veg);
      g.chop(StationId.vegetable);
      g.chop(StationId.vegetable);
      g.chop(StationId.vegetable);
      h.wait(g, 9000);
      app.game.act((g) => g.selectOrder(ids[1]));
      app.container.read(stationProvider.notifier).state = StationId.vegetable;
      app.container.read(selectedIngredientProvider.notifier).state = 'mozzarella';
      await app.settle(14);
      await app.snap('$dir/kitchen_$name.png');
      if (name == 'wide') {
        g.session.prepared['mozzarella'] = 3;
        app.game.act((g) => g.startPreparation('mozzarella'));
        app.game.act((g) => g.grate(3));
        app.container.read(stationProvider.notifier).state = StationId.cheese;
        app.game.act((g) => g.selectOrder(ids[0]));
        await app.settle(10);
        await app.snap('$dir/kitchen_cheese.png');
        h.wait(g, 9000);
        final p = g.session.activePizza!;
        app.game.act((g) => g.removeFromOven(p.id));
        app.game.act((g) => g.planSlices(8));
        app.game.act((g) => g.cutPizza());
        final sauce = g.session.level.ingredients.firstWhere((i) => g.catalog.ingredient(i).isSauce && g.catalog.ingredient(i).prep.steps.length > 2);
        g.session.prepared[sauce] = 1;
        app.game.act((g) => g.startPreparation(sauce));
        app.container.read(stationProvider.notifier).state = StationId.sauce;
        await app.settle(16);
        await app.snap('$dir/kitchen_cut.png');
        for (final i in g.preparation.current(StationId.sauce)!.step.items.toList()) {
          app.game.act((g) => g.addSauceItem(i));
        }
        while (!p.isFullyCut) {
          app.game.act((g) => g.cutPizza());
        }
        await app.settle(16);
        await app.snap('$dir/kitchen_sliced.png');
        app.game.act((g) => g.stir(9));
        app.game.act((g) => g.boxPizza());
        await app.settle(30);
        await app.snap('$dir/kitchen_box.png');
        app.game.act((g) => g.servePizza(p.id, p.orderId));
        app.container.read(stationProvider.notifier).state = StationId.dough;
        await app.settle(10);
        await app.snap('$dir/kitchen_served.png');
        app.game.act((g) => g.finishDay());
        await app.settle(20);
        await app.snap('$dir/result.png');
      }
      await app.close();
    });
  }
}

class _Blocked extends UpdateNotifier {
  _Blocked(this.rule);
  final UpdateRule rule;
  @override
  UpdateRule build() => rule;
}
