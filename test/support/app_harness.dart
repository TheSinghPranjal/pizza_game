import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pizza_game/app/app.dart';
import 'package:pizza_game/app/providers.dart';
import 'package:pizza_game/app/router.dart';
import 'package:pizza_game/features/progression/domain/progress_manager.dart';
import 'package:pizza_game/features/restaurant/data/save_game_manager.dart';
import 'package:pizza_game/features/restaurant/domain/game_session.dart';

import 'package:pizza_game/features/restaurant/presentation/kitchen_shared.dart';

import 'harness.dart';

const phoneWide = Size(844, 390), phone169 = Size(667, 375), tablet43 = Size(1024, 768), androidTablet = Size(1280, 800);

bool _fonts = false;

Future<void> loadFonts() async {
  if (_fonts) return;
  _fonts = true;
  for (final (family, files) in const [
    ('Mali', ['Mali-SemiBold', 'Mali-Bold']),
    ('Chewy', ['Chewy-Regular']),
  ]) {
    final l = FontLoader(family);
    for (final f in files) {
      l.addFont(File('assets/fonts/$f.ttf').readAsBytes().then((b) => ByteData.sublistView(b)));
    }
    await l.load();
  }
}

class AppUnderTest {
  AppUnderTest(this.tester, this.container, this.store);
  final WidgetTester tester;
  final ProviderContainer container;
  final MemoryStore store;

  GameNotifier get game => container.read(gameProvider.notifier);
  GameSession get session => container.read(gameProvider)!.session;

  /// Advances frames while letting real image decoding finish.
  Future<void> settle([int rounds = 8]) async {
    for (var i = 0; i < rounds; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 25)));
      await tester.pump(const Duration(milliseconds: 40));
    }
  }

  Future<void> goDay(int day) async {
    game.startLevel(container.read(catalogProvider).day(day), GameMode.story);
    container.read(routerProvider).go('/kitchen');
    await settle(14);
  }

  Future<void> snap(String path) async {
    final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('shot')));
    await tester.runAsync(() async {
      final image = await boundary.toImage(pixelRatio: 1.6);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      await File(path).writeAsBytes(bytes!.buffer.asUint8List());
    });
  }

  Future<void> close() async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 3));
  }
}

Future<AppUnderTest> launch(WidgetTester tester, {Size size = phoneWide, PlayerProgress? progress, MemoryStore? store, List<Override> overrides = const []}) async {
  tester.view
    ..physicalSize = size * 2
    ..devicePixelRatio = 2;
  addTearDown(tester.view.reset);
  final s = store ?? MemoryStore(), save = SaveGameManager(s);
  late final ProviderContainer container;
  await tester.runAsync(() async {
    await loadFonts();
    if (progress != null) await save.saveProgress(progress);
    container = ProviderContainer(overrides: [catalogProvider.overrideWithValue(await loadCatalog()), saveProvider.overrideWithValue(save), ...overrides]);
  });
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: const RepaintBoundary(key: ValueKey('shot'), child: PizzaShopApp()),
    ),
  );
  final app = AppUnderTest(tester, container, s);
  await app.settle();
  return app;
}

/// Progress of someone well into the game, with the guide switched off.
PlayerProgress veteran([int day = 100]) =>
    PlayerProgress(coins: 900, xp: 900, reputation: 120, highestDay: day, stars: {for (var i = 1; i < day; i++) i: 1 + i % 3}, tutorialSkipped: true);

/// Real touches, aimed at the same named places the guide points to.
extension Touches on AppUnderTest {
  Finder target(String name) => find.byKey(container.read(targetKeysProvider).find(name)!);
  Offset at(String name) => tester.getCenter(target(name));

  Future<void> tapTarget(String name) async {
    await tester.tapAt(at(name));
    await settle(3);
  }

  Future<void> tapText(String text) async {
    await tester.tap(find.text(text).last);
    await settle(12);
  }

  Future<void> stroke(List<Offset> points, {int steps = 6}) async {
    final g = await tester.startGesture(points.first);
    for (var i = 1; i < points.length; i++) {
      for (var s = 1; s <= steps; s++) {
        await g.moveTo(Offset.lerp(points[i - 1], points[i], s / steps)!);
        await tester.pump(const Duration(milliseconds: 8));
      }
    }
    await tester.pump(const Duration(milliseconds: 120));
    await g.up();
    await settle(2);
  }

  /// Lets game time pass through the real ticker.
  Future<void> play(int ms) async {
    for (var t = 0; t < ms; t += 100) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> playUntil(bool Function() done, {int maxMs = 60000}) async {
    for (var t = 0; t < maxMs && !done(); t += 100) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(done(), isTrue, reason: 'waited $maxMs ms of game time');
    await settle(3);
  }
}
