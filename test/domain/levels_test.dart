import 'package:flutter_test/flutter_test.dart';
import 'package:pizza_game/features/progression/domain/level_config.dart';
import 'package:pizza_game/features/progression/domain/level_manager.dart';
import 'package:pizza_game/features/restaurant/domain/game_session.dart';

import '../support/harness.dart';
import '../support/simulated_player.dart';

void main() {
  test('all 100 days and 12 challenges load and validate', () async {
    final c = await loadCatalog(), m = LevelManager(c);
    expect(c.levels.length, 100);
    expect([for (final l in c.levels) l.number], [for (var i = 1; i <= 100; i++) i]);
    expect(c.challenges.length, 12);
    for (final l in [...c.levels, ...c.challenges]) {
      expect(m.validate(l), isEmpty, reason: l.id);
    }
  });

  test('the validator catches a locked ingredient and missing stock', () async {
    final c = await loadCatalog(), m = LevelManager(c);
    final json = c.day(30).toJson()
      ..['unlockDay'] = 5
      ..['rawStock'] = <String, int>{};
    final problems = m.validate(LevelConfig.fromJson(json));
    expect(problems.any((p) => p.contains('locked')), isTrue);
    expect(problems.any((p) => p.contains('needs')), isTrue);
  });

  for (final (pace, minPass) in [(1.0, 100), (1.5, 100)]) {
    test('a simulated player at pace $pace finishes every day with no upgrades', () async {
      final c = await loadCatalog();
      var passed = 0;
      final report = StringBuffer();
      for (final l in c.levels) {
        final g = newGame(c, l, day: l.number);
        SimulatedPlayer(g, pace: pace).playDay();
        final r = g.result, s = g.session;
        if (r.passed) passed++;
        expect(s.served + s.lost, l.orders.length, reason: l.id);
        expect([...s.raw.values, ...s.prepared.values].every((n) => n >= 0), isTrue);
        report.write(
          '${l.number}:${r.stars}*${s.lost > 0 ? " lost${s.lost}" : ""}${r.objectiveMet || l.objective == null ? "" : " obj-"} ${(s.clockMs / 60000).toStringAsFixed(1)}m | ',
        );
      }
      printOnFailure(report.toString());
      // ignore: avoid_print
      if (const bool.fromEnvironment('REPORT')) print('pace $pace\n$report');
      expect(passed, greaterThanOrEqualTo(minPass));
    });
  }

  test('every challenge can be finished', () async {
    final c = await loadCatalog();
    for (final l in c.challenges) {
      final g = newGame(c, l, mode: GameMode.challenge);
      SimulatedPlayer(g).playDay();
      expect(g.result.passed, isTrue, reason: l.id);
    }
  });
}
