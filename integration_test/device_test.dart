
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:pizza_game/app/providers.dart';
import 'package:pizza_game/app/router.dart';
import 'package:pizza_game/features/ingredients/domain/ingredient.dart';
import 'package:pizza_game/features/kitchen/presentation/workbench.dart';
import 'package:pizza_game/features/orders/domain/order.dart';
import 'package:pizza_game/features/restaurant/domain/game_session.dart';
import 'package:pizza_game/main.dart' as app;

/// Runs on a phone, tablet, simulator or emulator with real storage and sound:
/// flutter test integration_test/device_test.dart -d DEVICE
void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized()..framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  testWidgets('a busy kitchen runs smoothly and is saved to the device', (t) async {
    await app.main();
    await Future<void>.delayed(const Duration(seconds: 3));
    final c = ProviderScope.containerOf(t.element(find.byType(Scaffold).first));
    await c.read(saveProvider).clearSession();
    final n = c.read(gameProvider.notifier);
    n.startLevel(c.read(catalogProvider).day(100), GameMode.story);
    c.read(routerProvider).go('/kitchen');
    await Future<void>.delayed(const Duration(seconds: 2));
    expect(find.byType(Workbench), findsOneWidget);
    expect(t.view.physicalSize.width, greaterThan(t.view.physicalSize.height));

    final s = c.read(gameProvider)!.session;
    for (final i in s.level.ingredients) {
      s.raw[i] = 20;
    }
    final frames = <FrameTiming>[];
    void collect(List<FrameTiming> f) => frames.addAll(f);
    SchedulerBinding.instance.addTimingsCallback(collect);
    for (var i = 0; i < 160; i++) {
      for (final o in s.orders.toList()) {
        if (o.status == OrderStatus.waiting) n.act((g) => g.acceptOrder(o.id));
      }
      n.act((g) => g.takeDough());
      n.act((g) => g.rollDough(.12, .1));
      n.act((g) => g.grate(.2));
      if (i % 8 == 0) n.act((g) => g.chop(StationId.vegetable));
      if (i == 4) {
        for (final id in ['mozzarella', 'tomato', 'tomato_sauce', 'sausage']) {
          if (s.level.ingredients.contains(id)) n.act((g) => g.startPreparation(id));
        }
      }
      await Future<void>.delayed(const Duration(milliseconds: 50));
    }
    SchedulerBinding.instance.removeTimingsCallback(collect);
    int at(Duration Function(FrameTiming) f, double q) => (frames.map(f).toList()..sort())[((frames.length - 1) * q).round()].inMicroseconds;
    debugPrint(
      'FRAMES ${frames.length}; build p50 ${at((f) => f.buildDuration, .5)}us p90 ${at((f) => f.buildDuration, .9)}us p99 ${at((f) => f.buildDuration, .99)}us; '
      'raster p50 ${at((f) => f.rasterDuration, .5)}us p90 ${at((f) => f.rasterDuration, .9)}us p99 ${at((f) => f.rasterDuration, .99)}us',
    );
    expect(frames.length, greaterThan(100));

    n.suspend();
    await Future<void>.delayed(const Duration(milliseconds: 500));
    final saved = c.read(saveProvider).loadSession();
    expect(saved?.session.runId, s.runId);
    n.wake();
    await Future<void>.delayed(const Duration(seconds: 1));
    expect(t.takeException(), isNull);
    expect(binding.failureMethodsDetails, isEmpty);
    await c.read(saveProvider).clearSession();
  });
}
