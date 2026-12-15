import 'dart:math';

import '../../../core/errors/action_result.dart';
import '../../../core/utilities/json.dart';
import '../../restaurant/domain/game_session.dart';
import '../../upgrades/domain/upgrade.dart';
import 'reward_manager.dart';

class PlayerProgress {
  PlayerProgress({
    this.coins = 0,
    this.xp = 0,
    this.reputation = 0,
    this.highestDay = 1,
    Map<int, int>? stars,
    Map<int, int>? challengeStars,
    Map<String, int>? upgrades,
    Set<String>? tutorialSteps,
    this.tutorialSkipped = false,
    List<String>? claimedRuns,
    this.totalServed = 0,
  }) : stars = stars ?? {},
       challengeStars = challengeStars ?? {},
       upgrades = upgrades ?? {},
       tutorialSteps = tutorialSteps ?? {},
       claimedRuns = claimedRuns ?? [];

  factory PlayerProgress.fromJson(Json j) {
    Map<int, int> ints(Object? m) => {for (final e in intMap(m).entries) int.parse(e.key): e.value};
    return PlayerProgress(
      coins: j['coins'],
      xp: j['xp'],
      reputation: j['reputation'],
      highestDay: j['highestDay'],
      stars: ints(j['stars']),
      challengeStars: ints(j['challengeStars']),
      upgrades: intMap(j['upgrades']),
      tutorialSteps: (j['tutorialSteps'] as List).cast<String>().toSet(),
      tutorialSkipped: j['tutorialSkipped'],
      claimedRuns: (j['claimedRuns'] as List).cast<String>().toList(),
      totalServed: j['totalServed'],
    );
  }

  int coins;
  int xp;
  int reputation;
  int highestDay;
  final Map<int, int> stars;
  final Map<int, int> challengeStars;
  final Map<String, int> upgrades;
  final Set<String> tutorialSteps;
  bool tutorialSkipped;

  /// Recent run IDs already paid, so one day cannot pay twice.
  final List<String> claimedRuns;
  int totalServed;

  int get totalStars => stars.values.fold(0, (a, b) => a + b);
  int get chefLevel => 1 + sqrt(xp / 60).floor();
  double get chefLevelProgress {
    final l = chefLevel - 1, from = 60 * l * l, to = 60 * (l + 1) * (l + 1);
    return (xp - from) / (to - from);
  }

  Json toJson() => {
    'coins': coins,
    'xp': xp,
    'reputation': reputation,
    'highestDay': highestDay,
    'stars': {for (final e in stars.entries) '${e.key}': e.value},
    'challengeStars': {for (final e in challengeStars.entries) '${e.key}': e.value},
    'upgrades': upgrades,
    'tutorialSteps': tutorialSteps.toList(),
    'tutorialSkipped': tutorialSkipped,
    'claimedRuns': claimedRuns,
    'totalServed': totalServed,
  };
}

/// Pays finished days, unlocks the next one, and sells upgrades.
class ProgressManager {
  const ProgressManager({this.lastDay = 100});

  final int lastDay;

  /// Returns false, and changes nothing, if this run was already paid.
  bool claim(PlayerProgress p, DayResult r) {
    if (p.claimedRuns.contains(r.runId)) return false;
    p.claimedRuns.add(r.runId);
    if (p.claimedRuns.length > 30) p.claimedRuns.removeAt(0);
    p
      ..coins += r.payout
      ..xp += r.xp
      ..reputation += r.reputation
      ..totalServed += r.served;
    if (r.mode == GameMode.story) {
      if (r.stars > (p.stars[r.number] ?? 0)) p.stars[r.number] = r.stars;
      if (r.passed && r.number == p.highestDay) p.highestDay = min(lastDay, p.highestDay + 1);
    } else if (r.mode == GameMode.challenge && r.stars > (p.challengeStars[r.number] ?? 0)) {
      p.challengeStars[r.number] = r.stars;
    }
    return true;
  }

  bool isUnlocked(PlayerProgress p, int day) => day <= p.highestDay;

  ActionResult buy(PlayerProgress p, Upgrade u) {
    final level = p.upgrades[u.id] ?? 0;
    if (level >= u.maxLevel) return const ActionResult.refused('Already the best there is');
    if (p.highestDay < u.unlockDay) return ActionResult.refused('Opens on day ${u.unlockDay}');
    if (p.coins < u.costs[level]) return const ActionResult.refused('Not enough coins yet');
    p
      ..coins -= u.costs[level]
      ..upgrades[u.id] = level + 1;
    return const ActionResult.done();
  }
}
