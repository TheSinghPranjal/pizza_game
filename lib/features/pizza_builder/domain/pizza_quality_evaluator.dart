import '../../../core/constants/tuning.dart';
import '../../oven/domain/oven_manager.dart';
import 'pizza.dart';

/// How well the pizza was made, whatever was ordered. 0 to 1.
class PizzaQualityEvaluator {
  const PizzaQualityEvaluator();

  double coverage(Pizza p) => (p.sauceCoverage / Tuning.goodCoverage).clamp(0.0, 1.0);

  /// 1 when pieces balance around the centre, lower when they are all on one side.
  double spread(Pizza p) {
    if (p.placements.length < 3) return p.placements.isEmpty ? .6 : .85;
    var x = 0.0, y = 0.0;
    for (final q in p.placements) {
      x += q.x;
      y += q.y;
    }
    final n = p.placements.length, off = (x / n) * (x / n) + (y / n) * (y / n);
    return (1.08 - off * 2.2).clamp(.3, 1.0);
  }

  double bake(Pizza p) => switch (OvenManager.zoneOf(p.bakeLevel)) {
    BakeZone.raw => .2,
    BakeZone.burnt => .25,
    _ => 1,
  };

  double evaluate(Pizza p) => .4 * coverage(p) + .2 * spread(p) + .2 * p.shapeQuality + .2 * bake(p);
}
