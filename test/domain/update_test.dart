import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pizza_game/features/settings/domain/game_settings.dart';
import 'package:pizza_game/features/update/data/update_source.dart';
import 'package:pizza_game/features/update/domain/update_rule.dart';

void main() {
  const url = 'https://example.com/app';
  bool blocks(String min, String have) => UpdateRule(minVersion: min, storeUrl: url).blocks(have);

  test('only older versions are blocked', () {
    expect(blocks('1.2.0', '1.1.9'), isTrue);
    expect(blocks('1.10.0', '1.9.0'), isTrue);
    expect(blocks('2', '1.99.99+7'), isTrue);
    expect(blocks('1.2.0', '1.2.0+3'), isFalse);
    expect(blocks('1.2', '1.2.0'), isFalse);
    expect(blocks('1.2.0', '2.0.0'), isFalse);
    expect(blocks('1.2.0', 'unknown'), isFalse);
  });

  test('an unusable rule is ignored', () {
    expect(UpdateRule.parse({'minVersion': '1.2.0', 'storeUrl': url})?.minVersion, '1.2.0');
    for (final bad in <Object?>[
      null,
      'text',
      <String, Object?>{},
      {'minVersion': '1.2.0'},
      {'minVersion': 'soon', 'storeUrl': url},
      {'minVersion': 2, 'storeUrl': url},
      {'minVersion': '1.2.0', 'storeUrl': 'http://example.com'},
      {'minVersion': '1.2.0', 'storeUrl': ''},
    ]) {
      expect(UpdateRule.parse(bad), isNull, reason: '$bad');
    }
  });

  test('the published file is read per platform and errors are thrown', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    var status = 200, body = '{"android": {"minVersion": "3.0.0", "storeUrl": "$url"}, "ios": {"minVersion": "4.0.0", "storeUrl": "$url"}}';
    server.listen((r) {
      r.response
        ..statusCode = status
        ..write(body)
        ..close();
    });
    final source = WebUpdateSource('http://127.0.0.1:${server.port}/');
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    expect((await source.fetch())?.minVersion, '3.0.0');
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    expect((await source.fetch())?.minVersion, '4.0.0');
    body = '<html>';
    await expectLater(source.fetch(), throwsFormatException);
    status = 404;
    await expectLater(source.fetch(), throwsA(isA<HttpException>()));
  });

  test('settings keep the look, and old saves follow the device', () {
    expect(GameSettings.fromJson(const GameSettings(look: Look.dark).toJson()).look, Look.dark);
    expect(GameSettings.fromJson({'sound': false}).look, Look.auto);
    expect(GameSettings.fromJson({'look': 'sparkly'}).look, Look.auto);
  });
}
