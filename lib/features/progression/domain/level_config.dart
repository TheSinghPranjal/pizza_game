import '../../../core/utilities/json.dart';
import '../../ingredients/domain/ingredient.dart';
import '../../orders/domain/order.dart';

enum ObjectiveType { perfect, happyAll, parallel, noBurn, noWaste, fast }

class LevelObjective {
  const LevelObjective(this.type, this.value, this.text, this.reward);

  factory LevelObjective.fromJson(Json j) => LevelObjective(ObjectiveType.values.byName(j['type']), j['value'], j['text'], j['reward']);

  final ObjectiveType type;
  final int value;
  final String text;
  final int reward;

  Json toJson() => {'type': type.name, 'value': value, 'text': text, 'reward': reward};
}

/// One restaurant day. The same shape describes story days, challenges and generated modes.
class LevelConfig {
  const LevelConfig({
    required this.id,
    required this.number,
    required this.name,
    required this.focus,
    required this.unlockDay,
    required this.ovens,
    required this.maxWaiting,
    required this.patienceMs,
    required this.targetCoins,
    required this.twoStarCoins,
    required this.threeStarCoins,
    required this.ingredients,
    required this.stations,
    required this.rawStock,
    required this.preparedStock,
    required this.orders,
    this.limitedStock = false,
    this.timeGoalMs,
    this.objective,
  });

  factory LevelConfig.fromJson(Json j) => LevelConfig(
    id: j['id'],
    number: j['number'],
    name: j['name'],
    focus: j['focus'],
    unlockDay: j['unlockDay'],
    ovens: j['ovens'],
    maxWaiting: j['maxWaiting'],
    patienceMs: j['patienceMs'],
    targetCoins: j['targetCoins'],
    twoStarCoins: j['twoStarCoins'],
    threeStarCoins: j['threeStarCoins'],
    ingredients: (j['ingredients'] as List).cast<String>(),
    stations: {for (final s in j['stations'] as List) StationId.values.byName(s)},
    rawStock: intMap(j['rawStock']),
    preparedStock: intMap(j['preparedStock']),
    orders: listOf(j['orders'], OrderSpec.fromJson),
    limitedStock: j['limitedStock'] ?? false,
    timeGoalMs: j['timeGoalMs'],
    objective: j['objective'] == null ? null : LevelObjective.fromJson((j['objective'] as Map).cast()),
  );

  final String id;
  final int number;
  final String name;
  final String focus;
  final int unlockDay;
  final int ovens;
  final int maxWaiting;
  final int patienceMs;
  final int targetCoins;
  final int twoStarCoins;
  final int threeStarCoins;
  final List<String> ingredients;
  final Set<StationId> stations;
  final Map<String, int> rawStock;
  final Map<String, int> preparedStock;
  final List<OrderSpec> orders;
  final bool limitedStock;
  final int? timeGoalMs;
  final LevelObjective? objective;

  int get customerCount => orders.length;

  Json toJson() => {
    'id': id,
    'number': number,
    'name': name,
    'focus': focus,
    'unlockDay': unlockDay,
    'ovens': ovens,
    'maxWaiting': maxWaiting,
    'patienceMs': patienceMs,
    'targetCoins': targetCoins,
    'twoStarCoins': twoStarCoins,
    'threeStarCoins': threeStarCoins,
    'ingredients': ingredients,
    'stations': [for (final s in stations) s.name],
    'rawStock': rawStock,
    'preparedStock': preparedStock,
    'orders': [for (final o in orders) o.toJson()],
    'limitedStock': limitedStock,
    'timeGoalMs': timeGoalMs,
    'objective': objective?.toJson(),
  };
}
