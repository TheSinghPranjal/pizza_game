import '../../customers/domain/customer.dart';
import '../../orders/domain/order.dart';
import '../../restaurant/domain/game_session.dart';
import 'level_config.dart';

class OrderReward {
  const OrderReward(this.coins, this.tip, this.xp, this.reputation);
  final int coins;
  final int tip;
  final int xp;
  final int reputation;
}

class DayResult {
  const DayResult({
    required this.runId,
    required this.mode,
    required this.number,
    required this.stars,
    required this.coins,
    required this.tips,
    required this.objectiveMet,
    required this.objectiveReward,
    required this.payout,
    required this.xp,
    required this.reputation,
    required this.served,
    required this.lost,
    required this.perfect,
  });

  final String runId;
  final GameMode mode;
  final int number;
  final int stars;
  final int coins;
  final int tips;
  final bool objectiveMet;
  final int objectiveReward;

  /// Coins added to the player's savings.
  final int payout;
  final int xp;
  final int reputation;
  final int served;
  final int lost;
  final int perfect;

  bool get passed => stars > 0;
}

/// Turns service quality into coins, tips, XP and stars. Does not store anything.
class RewardManager {
  const RewardManager();

  /// Menu price. `tool/generate_data.py` uses the same formula; a test compares them.
  static int orderValue({required PizzaSize size, required String sauceId, required BakePreference bake, required List<ToppingRequirement> toppings}) {
    final v =
        12 +
        size.index * 3 +
        toppings.fold(0, (s, t) => s + t.count) * .7 +
        (sauceId != 'tomato_sauce' ? 2 : 0) +
        (toppings.any((t) => t.half != PizzaHalf.whole) ? 3 : 0) +
        (bake != BakePreference.perfect ? 1 : 0);
    return (v + .5).floor();
  }

  /// Mostly about the pizza; waiting time is a small part.
  double satisfaction({required double accuracy, required double quality, required double patience, required Personality guest}) {
    final base = .62 * accuracy + .25 * quality + .13 * patience;
    return (1 - (1 - base) * guest.strictness).clamp(0.0, 1.0);
  }

  OrderReward forOrder({required int value, required double accuracy, required double satisfaction, required Personality guest, double decor = 1}) {
    final coins = (value * (.4 + .6 * accuracy)).round();
    final tip = satisfaction < .65 ? 0 : (value * .35 * satisfaction * satisfaction * guest.tipFactor * decor).round();
    return OrderReward(
      coins,
      tip,
      10 + (10 * satisfaction).round(),
      satisfaction >= .85
          ? 2
          : satisfaction >= .6
          ? 1
          : 0,
    );
  }

  bool objectiveMet(GameSession s) {
    final o = s.level.objective;
    if (o == null || s.served == 0) return false;
    return switch (o.type) {
      ObjectiveType.perfect => s.perfect >= o.value,
      ObjectiveType.happyAll => s.lost == 0,
      ObjectiveType.parallel => s.maxParallel >= o.value,
      ObjectiveType.noBurn => s.burnt == 0,
      ObjectiveType.noWaste => s.discarded == 0,
      ObjectiveType.fast => s.clockMs <= o.value * 1000,
    };
  }

  DayResult forDay(GameSession s) {
    final earned = s.coins + s.tips, l = s.level, met = objectiveMet(s);
    final stars = switch (s.mode) {
      GameMode.relaxed || GameMode.freeCooking => 0,
      GameMode.timeChallenge =>
        s.served < l.targetCoins
            ? 0
            : s.clockMs < s.timeLimitMs! * .6
            ? 3
            : s.clockMs < s.timeLimitMs! * .8
            ? 2
            : 1,
      _ =>
        earned >= l.threeStarCoins
            ? 3
            : earned >= l.twoStarCoins
            ? 2
            : earned >= l.targetCoins
            ? 1
            : 0,
    };
    final bonus = met && stars > 0 ? l.objective!.reward : 0;
    return DayResult(
      runId: s.runId,
      mode: s.mode,
      number: l.number,
      stars: stars,
      coins: s.coins,
      tips: s.tips,
      objectiveMet: met,
      objectiveReward: bonus,
      payout: ((s.purse < 0 ? 0 : s.purse) * s.rules.rewardFactor).round() + bonus,
      xp: s.xp,
      reputation: s.reputation,
      served: s.served,
      lost: s.lost,
      perfect: s.perfect,
    );
  }
}
