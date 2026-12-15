import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pizza_game/app/providers.dart';
import 'package:pizza_game/app/router.dart';
import 'package:pizza_game/features/customers/presentation/customer_area.dart';
import 'package:pizza_game/features/ingredients/domain/ingredient.dart';
import 'package:pizza_game/features/ingredients/presentation/ingredient_shelf.dart';
import 'package:pizza_game/features/kitchen/presentation/workbench.dart';
import 'package:pizza_game/features/orders/presentation/order_ticket.dart';
import 'package:pizza_game/features/oven/presentation/oven_panel.dart';
import 'package:pizza_game/features/pizza_builder/presentation/pizza_board.dart';
import 'package:pizza_game/features/restaurant/presentation/kitchen_shared.dart';
import 'package:pizza_game/features/restaurant/presentation/status_bar.dart';

import '../support/app_harness.dart';
import '../support/harness.dart' as h;

const sizes = {'16:9 phone': phone169, '19.5:9 phone': phoneWide, '4:3 tablet': tablet43, '16:10 tablet': androidTablet, '21:9 phone': Size(960, 411)};

/// Any overflow or layout error fails these tests by itself.
void main() {
  for (final MapEntry(key: name, value: size) in sizes.entries) {
    testWidgets('kitchen fits and keeps every area in view on $name', (t) async {
      final app = await launch(t, size: size, progress: veteran());
      await app.goDay(100);
      final g = app.container.read(gameProvider)!.game;
      h.stockUp(g);
      h.seat(g, 3);
      app.game.act((g) => g.selectOrder(g.session.openOrders.first.id));
      for (final s in const [StationId.dough, StationId.cheese, StationId.vegetable, StationId.sauce, StationId.meat]) {
        app.container.read(stationProvider.notifier).state = s;
        await app.settle(2);
      }
      final screen = Offset.zero & size;
      final rects = [
        for (final w in [CustomerArea, OrderTicket, PizzaBoard, OvenPanel, StationStrip, Workbench, IngredientShelf, StatusBar]) t.getRect(find.byType(w)),
      ];
      for (final r in rects) {
        expect(screen.contains(r.topLeft) && screen.inflate(.5).contains(r.bottomRight), isTrue, reason: '$r is off screen');
      }
      for (var i = 0; i < rects.length; i++) {
        for (var j = i + 1; j < rects.length; j++) {
          final o = rects[i].deflate(2).intersect(rects[j].deflate(2));
          expect(o.width > 0 && o.height > 0, isFalse, reason: 'areas $i and $j overlap');
        }
      }
      // The proportions the design calls for.
      expect(rects[0].width / size.width, inInclusiveRange(.17, .22));
      expect(rects[5].width / size.width, inInclusiveRange(.30, .36));
      await app.close();
    });

    testWidgets('menus fit on $name', (t) async {
      final app = await launch(t, size: size, progress: veteran(40));
      for (final p in ['/map', '/upgrades', '/challenges', '/']) {
        app.container.read(routerProvider).go(p);
        await app.settle(8);
      }
      await t.tap(find.bySemanticsLabel('Settings'));
      await app.settle();
      expect(find.text('Licences'), findsOneWidget);
      await app.tapText('Done');
      await app.tapText('Timed');
      await app.tapText('8 orders');
      expect(find.text('Serve 8 orders in 10:00'), findsOneWidget);
      await app.close();
    });
  }

  testWidgets('controls are large enough for small fingers', (t) async {
    final app = await launch(t, size: phone169, progress: veteran());
    await app.goDay(30);
    for (final name in ['station:dough', 'station:sauce', 'dough_take']) {
      final s = t.getSize(app.target(name)), scale = phone169.width / 1920;
      expect(s.shortestSide * scale, greaterThanOrEqualTo(36), reason: name);
    }
    await app.close();
  });

  testWidgets('safe areas keep controls clear of the notch', (t) async {
    t.view.padding = const FakeViewPadding(left: 118, right: 118, bottom: 42);
    final app = await launch(t, progress: veteran());
    await app.goDay(30);
    expect(t.getRect(find.byType(StatusBar)).left, greaterThanOrEqualTo(59));
    expect(t.getRect(find.byType(Workbench)).right, lessThanOrEqualTo(phoneWide.width - 59));
    await app.close();
  });
}
