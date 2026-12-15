import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:pizza_game/app/providers.dart';
import 'package:pizza_game/features/ingredients/domain/ingredient.dart';
import 'package:pizza_game/features/kitchen/domain/kitchen_task.dart';
import 'package:pizza_game/features/orders/domain/order.dart';
import 'package:pizza_game/features/pizza_builder/domain/pizza.dart';
import 'package:pizza_game/features/pizza_builder/presentation/pizza_board.dart';
import 'package:pizza_game/features/restaurant/presentation/kitchen_shared.dart';

import '../support/app_harness.dart';
import '../support/harness.dart' as h;

void main() {
  testWidgets('a child can finish day 1 with touches alone, led by the guide', (t) async {
    final app = await launch(t);
    expect(find.text('Day 1'), findsOneWidget);
    await app.tapText('Day 1');
    await t.tap(find.bySemanticsLabel('Day 1, First Slice'));
    await app.settle();
    await app.tapText('Open shop');
    await app.playUntil(() => app.session.orders.isNotEmpty);
    expect(find.text('A hungry guest! Tap to take the order.'), findsOneWidget);
    await app.tapTarget('guest');
    expect(app.session.activeOrder, isNotNull);

    await app.tapTarget('dough_take');
    final b = app.at('bench');
    for (var i = 0; i < 14 && app.session.dough!.size != PizzaSize.medium; i++) {
      await app.stroke([b, b + const Offset(45, 0), b - const Offset(45, 0), b]);
      if (app.session.dough!.size != PizzaSize.medium) await app.stroke([b, b + const Offset(0, 40), b - const Offset(0, 40), b]);
    }
    expect(app.session.dough!.size, PizzaSize.medium);
    await app.tapTarget('dough_ready');
    expect(app.session.doughRack, hasLength(1));
    await app.tapTarget('board');
    final p = app.session.activePizza!;

    await app.tapTarget('bowl:tomato_sauce');
    final c = app.at('board'), r = t.getSize(find.byType(PizzaBoard)).shortestSide * 667 / 1920 * .9;
    expect(r, greaterThan(80));
    await app.stroke([
      for (var y = -.55; y <= .56; y += .11) ...[
        c + Offset(-r * math.sqrt(math.max(0, .36 - y * y)), r * y),
        c + Offset(r * math.sqrt(math.max(0, .36 - y * y)), r * y),
      ],
    ], steps: 8);
    expect(p.sauceCoverage, greaterThan(.8));

    await app.tapTarget('bowl:mozzarella');
    for (final o in const [Offset(-.3, -.2), Offset(.3, -.2), Offset(-.2, .3), Offset(.25, .25)]) {
      await t.tapAt(c + o * r);
      await app.settle(2);
    }
    expect(p.countOf('mozzarella'), 4);
    await app.tapTarget('to_oven');
    expect(p.stage, PizzaStage.baking);
    await app.playUntil(() => app.container.read(gameProvider)!.game.oven.taskFor(p.id)!.status == TaskStatus.ready);
    await app.tapTarget('oven');
    expect(p.stage, PizzaStage.cutting);
    await t.tap(find.bySemanticsLabel('6 slices'));
    await app.settle(3);
    for (var i = 0; i < 3; i++) {
      await app.stroke([c - Offset(0, r * .3), c + Offset(0, r * .3)]);
    }
    expect(p.isFullyCut, isTrue);
    await app.tapTarget('box');
    await app.settle(20);
    await app.tapTarget('serve');
    await app.playUntil(() => app.container.read(gameProvider)!.result != null, maxMs: 12000);
    await app.settle();
    expect(app.container.read(gameProvider)!.result!.stars, greaterThanOrEqualTo(1));
    expect(app.container.read(progressProvider).data.highestDay, 2);
    expect(app.container.read(progressProvider).data.tutorialSteps.length, greaterThan(8));
    expect(find.text('Next day'), findsOneWidget);
    await app.close();
  });

  testWidgets('stations answer to touch: chop, grate, pot and collect', (t) async {
    final app = await launch(t, progress: veteran());
    await app.goDay(30);
    final prep = app.container.read(gameProvider)!.game.preparation;
    app.session.prepared.clear();

    await app.tapTarget('station:vegetable');
    final veg = app.session.level.ingredients.firstWhere((i) => app.container.read(catalogProvider).ingredient(i).prep.station == StationId.vegetable);
    await app.tapTarget('raw:$veg');
    final b = app.at('bench');
    for (var i = 0; i < 30 && prep.current(StationId.vegetable)?.status == TaskStatus.inProgress; i++) {
      await app.stroke([b - const Offset(50, 0), b + const Offset(50, 0)], steps: 4);
    }
    // The last cut sends the batch straight to its bowl.
    expect(prep.current(StationId.vegetable), isNull);
    expect(app.session.prepared[veg], greaterThan(0));

    await app.tapTarget('station:cheese');
    await app.tapTarget('raw:mozzarella');
    for (var i = 0; i < 30 && prep.current(StationId.cheese)?.status == TaskStatus.inProgress; i++) {
      await app.stroke([b - const Offset(40, 30), b + const Offset(-40, 40)], steps: 4);
    }
    expect(app.session.prepared['mozzarella'], greaterThan(0));

    await app.tapTarget('station:sauce');
    await app.tapTarget('raw:tomato_sauce');
    for (var guard = 0; guard < 60 && prep.current(StationId.sauce) != null; guard++) {
      final task = prep.current(StationId.sauce)!;
      if (task.status == TaskStatus.ready) {
        await t.tap(find.textContaining('Collect +'));
        await app.settle(4);
      } else if (task.step.type == StepType.add) {
        await t.tap(find.bySemanticsLabel('Add ${task.step.items.firstWhere((i) => !task.addedItems.contains(i))}'));
        await app.settle(2);
      } else if (task.step.type == StepType.stir) {
        await app.stroke([for (var a = 0; a <= 12; a++) b + Offset(math.cos(a * math.pi / 6) * 50, math.sin(a * math.pi / 6) * 30)], steps: 2);
      } else {
        await app.play(1000);
      }
    }
    expect(app.session.prepared['tomato_sauce'], greaterThan(0));
    await app.close();
  });

  testWidgets('toppings drag from a bowl, move, and come off; box drags to its own guest only', (t) async {
    final app = await launch(t, progress: veteran());
    await app.goDay(60);
    final g = app.container.read(gameProvider)!.game;
    h.stockUp(g);
    h.seat(g, 2);
    final first = app.session.openOrders.first, second = app.session.openOrders.toList()[1];
    app.game.act((g) => g.selectOrder(first.id));
    h.makeDough(g, first.spec.size, first.spec.crust);
    app.game.act((g) => g.placeBase(g.session.doughRack.last.id));
    h.spreadAll(g, first.spec.sauceId);
    app.game.act((g) => g.setPaused(false));
    await app.settle(12);
    final p = app.session.activePizza!, id = first.spec.toppings.first.id, c = app.at('board');
    final from = app.at('bowl:$id');
    await app.stroke([from, from - const Offset(0, 40), c], steps: 8);
    expect(p.countOf(id), 1, reason: 'dragged on from the shelf');
    final q = p.placements.single;
    await app.stroke([c, c + const Offset(25, 10)]);
    expect(q.x, greaterThan(.05), reason: 'moved with a finger');
    await t.tap(find.bySemanticsLabel('Undo'));
    await app.settle(2);
    expect(p.countOf(id), 0);
    app.game.act((g) => g.discardPizza());

    final boxed = h.cookActive(g);
    app.game.act((g) => g.setPaused(false));
    await app.settle(25);
    Offset guest(int n) => t.getCenter(find.bySemanticsLabel(RegExp('order $n\$')));
    await app.stroke([c, c - const Offset(40, 0), guest(second.orderNumber)], steps: 10);
    expect(app.session.served, 0, reason: 'the wrong guest politely refuses');
    expect(boxed.stage, PizzaStage.boxed);
    await app.settle(6);
    await app.stroke([c, c - const Offset(40, 0), guest(first.orderNumber)], steps: 10);
    expect(app.session.served, 1);
    await app.close();
  });

  testWidgets('an empty bowl opens its station', (t) async {
    final app = await launch(t, progress: veteran());
    await app.goDay(30);
    app.session.prepared['mozzarella'] = 0;
    app.game.act((g) => g.takeDough());
    await app.settle(3);
    await app.tapTarget('bowl:mozzarella');
    expect(app.container.read(stationProvider), StationId.cheese);
    expect(app.container.read(gameProvider)!.game.preparation.current(StationId.cheese)?.ingredientId, 'mozzarella');
    await app.close();
  });
}
