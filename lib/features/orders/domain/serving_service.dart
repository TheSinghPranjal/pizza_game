import '../../../core/errors/action_result.dart';
import '../../customers/domain/customer.dart';
import '../../pizza_builder/domain/pizza.dart';
import '../../pizza_builder/domain/pizza_quality_evaluator.dart';
import '../../progression/domain/reward_manager.dart';
import 'order.dart';
import 'recipe_matcher.dart';

class ServeOutcome {
  const ServeOutcome(this.match, this.quality, this.satisfaction, this.reward);
  final MatchReport match;
  final double quality;
  final double satisfaction;
  final OrderReward reward;

  bool get isPerfect => match.accuracy >= .97 && quality >= .8;
}

/// Checks who a pizza belongs to and judges it when it is handed over.
class ServingService {
  const ServingService({this.matcher = const RecipeMatcher(), this.quality = const PizzaQualityEvaluator(), this.rewards = const RewardManager()});

  final RecipeMatcher matcher;
  final PizzaQualityEvaluator quality;
  final RewardManager rewards;

  ActionResult canServe(Pizza p, CustomerOrder o) {
    if (p.stage != PizzaStage.boxed) return const ActionResult.refused('Box the pizza first');
    if (p.orderId != o.id) return const ActionResult.refused('That one is for someone else');
    if (!o.isOpen) return const ActionResult.refused('This guest has already left');
    return const ActionResult.done();
  }

  ServeOutcome judge(Pizza p, CustomerOrder o, Personality guest, {double decor = 1}) {
    final m = matcher.match(p, o.spec), q = quality.evaluate(p);
    final sat = rewards.satisfaction(accuracy: m.accuracy, quality: q, patience: o.patience, guest: guest);
    return ServeOutcome(m, q, sat, rewards.forOrder(value: o.spec.value, accuracy: m.accuracy, satisfaction: sat, guest: guest, decor: decor));
  }
}
