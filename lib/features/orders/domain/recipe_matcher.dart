import '../../oven/domain/oven_manager.dart';
import '../../pizza_builder/domain/pizza.dart';
import '../../pizza_builder/domain/pizza_builder_service.dart';
import 'order.dart';

enum MatchIssue { size, crust, sauce, cheese, missingTopping, extraTopping, toppingCount, wrongHalf, bake, slices }

class MatchReport {
  const MatchReport(this.scores, this.issues, this.missing, this.extra);

  final Map<String, double> scores;
  final Set<MatchIssue> issues;
  final List<String> missing;
  final List<String> extra;

  static const weights = {'size': .12, 'crust': .06, 'sauce': .16, 'cheese': .14, 'toppings': .30, 'halves': .06, 'bake': .10, 'slices': .06};

  /// 0 to 1.
  double get accuracy => weights.entries.fold(0.0, (s, e) => s + e.value * (scores[e.key] ?? 0));
}

/// Compares a finished pizza with what was ordered.
class RecipeMatcher {
  const RecipeMatcher();

  MatchReport match(Pizza p, OrderSpec o) {
    if (o.isFree) return MatchReport({for (final k in MatchReport.weights.keys) k: 1}, const {}, const [], const []);
    final issues = <MatchIssue>{}, missing = <String>[], extra = <String>[], s = <String, double>{};

    final sizeGap = (p.size.index - o.size.index).abs();
    s['size'] = const [1.0, .5, .2][sizeGap];
    if (sizeGap > 0) issues.add(MatchIssue.size);
    s['crust'] = p.crust == o.crust ? 1 : .6;
    if (p.crust != o.crust) issues.add(MatchIssue.crust);
    s['sauce'] = p.sauceId == o.sauceId ? 1 : 0;
    if (p.sauceId != o.sauceId) issues.add(MatchIssue.sauce);

    s['cheese'] = _count(p.countOf(o.cheeseId), o.cheeseCount);
    if (s['cheese']! < 1) issues.add(MatchIssue.cheese);

    final wanted = <String, int>{};
    for (final t in o.toppings) {
      wanted[t.id] = (wanted[t.id] ?? 0) + t.count;
    }
    var total = 0.0;
    for (final e in wanted.entries) {
      final have = p.countOf(e.key), score = _count(have, e.value);
      total += score;
      if (have == 0) {
        issues.add(MatchIssue.missingTopping);
        missing.add(e.key);
      } else if (score < 1) {
        issues.add(MatchIssue.toppingCount);
      }
    }
    for (final id in {for (final q in p.placements) q.ingredientId}) {
      if (id != o.cheeseId && !wanted.containsKey(id)) extra.add(id);
    }
    if (extra.isNotEmpty) issues.add(MatchIssue.extraTopping);
    s['toppings'] = ((wanted.isEmpty ? 1.0 : total / wanted.length) - extra.length * .25).clamp(0.0, 1.0);

    var halfPieces = 0, right = 0;
    for (final t in o.toppings.where((t) => t.half != PizzaHalf.whole)) {
      for (final q in p.placements.where((q) => q.ingredientId == t.id)) {
        halfPieces++;
        if (PizzaBuilderService.inHalf(q, t.half)) right++;
      }
    }
    s['halves'] = !o.isHalfAndHalf
        ? 1
        : halfPieces == 0
        ? 0
        : right / halfPieces;
    if (s['halves']! < .85) issues.add(MatchIssue.wrongHalf);

    final zone = OvenManager.zoneOf(p.bakeLevel);
    final gap = (zone.index - 1 - o.bake.index).abs();
    s['bake'] = gap == 0
        ? 1
        : gap == 1
        ? .6
        : .2;
    if (gap > 0) issues.add(MatchIssue.bake);

    s['slices'] = p.sliceCount == o.sliceCount
        ? 1
        : p.sliceCount == 0
        ? 0
        : .5;
    if (p.sliceCount != o.sliceCount) issues.add(MatchIssue.slices);
    return MatchReport(s, issues, missing, extra);
  }

  /// One piece either way is fine.
  static double _count(int have, int want) {
    if (have == 0) return want == 0 ? 1 : 0;
    final d = (have - want).abs();
    return d <= 1 ? 1 : (1 - .2 * (d - 1)).clamp(.2, 1.0);
  }
}
