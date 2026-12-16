import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pizza_game/app/providers.dart';
import 'package:pizza_game/core/audio/audio_service.dart';
import 'package:pizza_game/core/audio/feedback_director.dart';
import 'package:pizza_game/features/restaurant/data/save_game_manager.dart';
import 'package:pizza_game/features/restaurant/domain/game_event.dart';
import 'package:pizza_game/features/settings/domain/game_settings.dart';
import 'package:pizza_game/features/update/data/update_source.dart';
import 'package:pizza_game/features/update/domain/update_rule.dart';

import '../support/app_harness.dart';

class FakeSource implements UpdateSource {
  FakeSource(this.rule);
  UpdateRule? rule;
  bool offline = false;
  @override
  Future<UpdateRule?> fetch() async => offline ? throw const SocketException('offline') : rule;
  @override
  Future<String> installedVersion() async => '1.0.0';
}

class Recorder extends SilentAudio {
  final played = <String>[];
  @override
  void play(String effect, {double volume = 1}) => played.add(effect);
}

const newer = UpdateRule(minVersion: '1.1.0', storeUrl: 'https://example.com/app');

void main() {
  final wall = find.text('Time for an update!');

  testWidgets('an old version is stopped, stays stopped offline, and opens once allowed', (t) async {
    final source = FakeSource(newer), o = updateSourceProvider.overrideWithValue(source);
    final app = await launch(t, overrides: [o]);
    expect(wall, findsOneWidget);
    await t.tapAt(t.getCenter(find.text('Relaxed', skipOffstage: false)));
    await app.settle();
    expect(app.container.read(gameProvider), isNull, reason: 'the menu behind must not react');
    await app.close();

    source.offline = true;
    final again = await launch(t, store: app.store, overrides: [o]);
    expect(wall, findsOneWidget);
    source
      ..offline = false
      ..rule = null;
    await again.container.read(updateProvider.notifier).check();
    await again.settle();
    expect(wall, findsNothing);
    expect(SaveGameManager(app.store).loadUpdateRule(), isNull);
    await again.close();
  });

  testWidgets('offline on first launch, or up to date, the game opens', (t) async {
    final offline = await launch(t, overrides: [updateSourceProvider.overrideWithValue(FakeSource(newer)..offline = true)]);
    expect(wall, findsNothing);
    await offline.close();
    final current = await launch(
      t,
      overrides: [updateSourceProvider.overrideWithValue(FakeSource(const UpdateRule(minVersion: '1.0.0', storeUrl: 'https://example.com/app')))],
    );
    expect(wall, findsNothing);
    await current.close();
  });

  testWidgets('a day being cooked is never interrupted', (t) async {
    final source = FakeSource(newer)..offline = true;
    final app = await launch(t, progress: veteran(), overrides: [updateSourceProvider.overrideWithValue(source)]);
    await app.goDay(10);
    source.offline = false;
    await app.container.read(updateProvider.notifier).check();
    await app.settle();
    expect(wall, findsNothing);
    app.game.leave();
    await app.settle();
    expect(wall, findsOneWidget);
    await app.close();
  });

  for (final size in [phone169, phoneWide, tablet43]) {
    testWidgets('the update screen fits $size in the dark', (t) async {
      t.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
      addTearDown(t.platformDispatcher.clearPlatformBrightnessTestValue);
      final app = await launch(t, size: size, overrides: [updateSourceProvider.overrideWithValue(FakeSource(newer))]);
      expect(wall, findsOneWidget);
      await app.close();
    });
  }

  testWidgets('the look follows the device until chosen, and is remembered', (t) async {
    addTearDown(t.platformDispatcher.clearPlatformBrightnessTestValue);
    final app = await launch(t);
    Brightness now() => Theme.of(t.element(find.byType(Scaffold).first)).brightness;
    expect(now(), Brightness.light);
    t.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    await app.settle();
    expect(now(), Brightness.dark);
    await t.tap(find.bySemanticsLabel('Settings'));
    await app.settle();
    await t.tap(find.bySemanticsLabel('Auto colours').first);
    await app.settle();
    expect(now(), Brightness.light);
    await t.tap(find.bySemanticsLabel('Light mode').first);
    await app.settle();
    expect(now(), Brightness.dark);
    expect(SaveGameManager(app.store).loadSettings().look, Look.dark);
    await app.close();
  });

  testWidgets('every game event has a real sound; haptics obey the switch', (t) async {
    final buzzes = <Object?>[];
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (c) async {
      if (c.method == 'HapticFeedback.vibrate') buzzes.add(c.arguments);
      return null;
    });
    addTearDown(() => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
    final audio = Recorder(), f = FeedbackDirector(audio);
    for (final e in GameEventType.values) {
      f.handle(GameEvent(e));
    }
    f
      ..tap()
      ..reward();
    for (final s in audio.played) {
      expect(File('assets/audio/effects/$s.wav').existsSync(), isTrue, reason: s);
    }
    expect(buzzes, isNotEmpty);

    final quick = FeedbackDirector(audio);
    buzzes.clear();
    for (var i = 0; i < 5; i++) {
      quick.handle(const GameEvent(GameEventType.grated));
    }
    expect(buzzes.length, lessThan(5), reason: 'grating must not become a constant buzz');

    buzzes.clear();
    f.haptics = false;
    for (final e in GameEventType.values) {
      f.handle(GameEvent(e));
    }
    f
      ..tap()
      ..reward();
    expect(buzzes, isEmpty);
  });
}
