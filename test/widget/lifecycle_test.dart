import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pizza_game/app/providers.dart';
import 'package:pizza_game/app/router.dart';
import 'package:pizza_game/features/restaurant/domain/game_session.dart';

import '../support/app_harness.dart';
import '../support/harness.dart' as h;

void main() {
  void lifecycle(WidgetTester t, List<AppLifecycleState> states) => states.forEach(t.binding.handleAppLifecycleStateChanged);
  const leave = [AppLifecycleState.inactive, AppLifecycleState.hidden, AppLifecycleState.paused];
  const comeBack = [AppLifecycleState.hidden, AppLifecycleState.inactive, AppLifecycleState.resumed];

  testWidgets('a day survives the app being killed in the background', (t) async {
    final app = await launch(t, progress: veteran());
    await app.goDay(40);
    final g = app.container.read(gameProvider)!.game;
    h.stockUp(g);
    h.seat(g, 2);
    final p = h.cookActive(g);
    final run = app.session.runId, orders = app.session.orders.length;
    lifecycle(t, leave);
    await app.settle(2);
    await app.close();
    lifecycle(t, comeBack);

    final again = await launch(t, store: app.store);
    expect(find.text('Continue'), findsOneWidget);
    await again.tapText('Continue');
    expect(again.session.runId, run);
    expect(again.session.orders, hasLength(orders));
    expect(again.session.pizzas.single.id, p.id);
    expect(find.text('Kitchen paused'), findsOneWidget);
    final before = again.session.clockMs;
    await again.play(1000);
    expect(again.session.clockMs, before);
    await again.tapText('Keep cooking');
    await again.play(1000);
    expect(again.session.clockMs, greaterThan(before));
    await again.close();
  });

  testWidgets('the clock stops while the app is away and nothing doubles up', (t) async {
    final app = await launch(t, progress: veteran());
    await app.goDay(20);
    await app.play(500);
    lifecycle(t, leave);
    final at = app.session.clockMs;
    await app.play(5000);
    expect(app.session.clockMs, at);
    lifecycle(t, comeBack);
    lifecycle(t, leave);
    lifecycle(t, comeBack);
    await app.play(500);
    expect(app.session.clockMs, greaterThan(at));
    await app.close();
  });

  testWidgets('rewards are banked once and the finished day is gone', (t) async {
    final app = await launch(t, progress: veteran());
    await app.goDay(40);
    final g = app.container.read(gameProvider)!.game;
    h.stockUp(g);
    h.seat(g);
    final p = h.cookActive(g);
    final coins = app.container.read(progressProvider).data.coins;
    app.game.act((g) => g.servePizza(p.id, p.orderId));
    app.game.act((g) => g.finishDay());
    final paid = app.container.read(gameProvider)!.result!.payout;
    await app.settle();
    lifecycle(t, leave);
    lifecycle(t, comeBack);
    app.game.act((g) => g.finishDay());
    await app.settle();
    expect(app.container.read(progressProvider).data.coins, coins + paid);
    expect(app.container.read(saveProvider).loadSession(), isNull);
    expect(app.container.read(saveProvider).loadProgress().coins, coins + paid);
    await app.close();
  });

  testWidgets('every mode opens, pauses, and returns home', (t) async {
    final app = await launch(t, progress: veteran(50));
    for (final m in [GameMode.relaxed, GameMode.freeCooking, GameMode.timeChallenge]) {
      app.game.startMode(m, timeLimitMs: m == GameMode.timeChallenge ? 300000 : null);
      app.container.read(routerProvider).go('/kitchen');
      await app.settle();
      await app.play(1500);
      await t.tap(find.bySemanticsLabel('Pause'));
      await app.settle();
      await app.tapText('Save & leave');
      expect(app.container.read(gameProvider), isNull);
      expect(find.text('Continue'), findsOneWidget);
      await app.container.read(saveProvider).clearSession();
    }
    await app.close();
  });

  testWidgets('buying an upgrade spends coins and shows the new level', (t) async {
    final app = await launch(t, progress: veteran());
    app.container.read(routerProvider).go('/upgrades');
    await app.settle();
    await t.tap(find.text('80').first);
    await app.settle();
    expect(app.container.read(progressProvider).data.coins, 820);
    expect(app.container.read(progressProvider).data.upgrades['oven_speed'], 1);
    expect(find.textContaining('Now: 115% speed'), findsOneWidget);
    await app.close();
  });

  testWidgets('locked days stay shut and the guide can be skipped', (t) async {
    final app = await launch(t);
    app.container.read(routerProvider).go('/map');
    await app.settle();
    await t.tap(find.bySemanticsLabel(RegExp('^Day 2,.*locked')));
    await app.settle();
    expect(find.text('Open shop'), findsNothing);
    await app.goDay(1);
    await app.tapText('Skip');
    expect(app.container.read(progressProvider).data.tutorialSkipped, isTrue);
    expect(find.text('Skip'), findsNothing);
    await app.close();
  });
}
