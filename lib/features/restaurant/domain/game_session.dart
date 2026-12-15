import '../../../core/utilities/json.dart';
import '../../kitchen/domain/kitchen_task.dart';
import '../../orders/domain/order.dart';
import '../../pizza_builder/domain/pizza.dart';
import '../../progression/domain/level_config.dart';
import '../../upgrades/domain/upgrade.dart';

enum GameMode { story, relaxed, timeChallenge, freeCooking, challenge }

/// How a mode bends the shared engine.
class ModeRules {
  const ModeRules({this.patience = true, this.canBurn = true, this.endless = false, this.timeLimitMs, this.rewardFactor = 1});

  factory ModeRules.of(GameMode mode, {int? timeLimitMs}) => switch (mode) {
    GameMode.story || GameMode.challenge => const ModeRules(),
    GameMode.relaxed => const ModeRules(patience: false, canBurn: false, endless: true, rewardFactor: .5),
    GameMode.freeCooking => const ModeRules(patience: false, canBurn: false, endless: true, rewardFactor: 0),
    GameMode.timeChallenge => ModeRules(patience: false, timeLimitMs: timeLimitMs),
  };

  final bool patience;
  final bool canBurn;
  final bool endless;
  final int? timeLimitMs;
  final double rewardFactor;
}

class DoughWork {
  DoughWork({this.sx = .15, this.sy = .15, this.tosses = 0, this.crust = CrustType.regular});

  factory DoughWork.fromJson(Json j) =>
      DoughWork(sx: (j['sx'] as num).toDouble(), sy: (j['sy'] as num).toDouble(), tosses: j['tosses'], crust: CrustType.values.byName(j['crust']));

  double sx;
  double sy;
  int tosses;
  CrustType crust;

  double get radius => (sx + sy) / 2;

  /// Null while the dough is still too small for any pizza.
  PizzaSize? get size => radius < .34
      ? null
      : radius < .60
      ? PizzaSize.small
      : radius < .86
      ? PizzaSize.medium
      : PizzaSize.large;
  double get shapeQuality => (1 - (sx - sy).abs() * 1.1).clamp(.5, 1);

  Json toJson() => {'sx': sx, 'sy': sy, 'tosses': tosses, 'crust': crust.name};
}

/// Everything about the day in progress. Written only by the domain services.
class GameSession {
  GameSession({
    required this.runId,
    required this.mode,
    required this.level,
    required this.effects,
    this.timeLimitMs,
    this.seed = 1,
    Map<String, int>? raw,
    Map<String, int>? prepared,
    List<OrderSpec>? pending,
  }) : raw = raw ?? {...level.rawStock},
       prepared = prepared ?? {...level.preparedStock},
       pending = pending ?? [...level.orders];

  factory GameSession.fromJson(Json j) {
    final s =
        GameSession(
            runId: j['runId'],
            mode: GameMode.values.byName(j['mode']),
            level: LevelConfig.fromJson((j['level'] as Map).cast()),
            effects: UpgradeEffects.fromJson((j['effects'] as Map).cast()),
            timeLimitMs: j['timeLimitMs'],
            seed: j['seed'],
            raw: intMap(j['raw']),
            prepared: intMap(j['prepared']),
            pending: listOf(j['pending'], OrderSpec.fromJson),
          )
          ..clockMs = j['clockMs']
          ..userPaused = j['userPaused']
          ..activeOrderId = j['activeOrderId']
          ..nextId = j['nextId']
          ..nextOrderNumber = j['nextOrderNumber']
          ..lastArrivalMs = j['lastArrivalMs']
          ..idleSinceMs = j['idleSinceMs']
          ..coins = j['coins']
          ..tips = j['tips']
          ..spent = j['spent']
          ..xp = j['xp']
          ..reputation = j['reputation']
          ..served = j['served']
          ..lost = j['lost']
          ..perfect = j['perfect']
          ..discarded = j['discarded']
          ..burnt = j['burnt']
          ..maxParallel = j['maxParallel']
          ..finished = j['finished'];
    s.orders.addAll(listOf(j['orders'], CustomerOrder.fromJson));
    s.pizzas.addAll(listOf(j['pizzas'], Pizza.fromJson));
    s.doughRack.addAll(listOf(j['doughRack'], DoughBase.fromJson));
    s.tasks.addAll(listOf(j['tasks'], KitchenTask.fromJson));
    s.ovenQueue.addAll((j['ovenQueue'] as List).cast<String>());
    if (j['dough'] != null) s.dough = DoughWork.fromJson((j['dough'] as Map).cast());
    return s;
  }

  final String runId;
  final GameMode mode;
  final LevelConfig level;
  final UpgradeEffects effects;
  final int? timeLimitMs;
  final int seed;

  late final ModeRules rules = ModeRules.of(mode, timeLimitMs: timeLimitMs);

  /// Game time. Stops while paused; never jumps.
  int clockMs = 0;
  bool userPaused = false;

  final Map<String, int> raw;
  final Map<String, int> prepared;
  final List<OrderSpec> pending;
  final List<CustomerOrder> orders = [];
  final List<Pizza> pizzas = [];
  final List<DoughBase> doughRack = [];
  final List<KitchenTask> tasks = [];
  final List<String> ovenQueue = [];
  DoughWork? dough;
  String? activeOrderId;

  int nextId = 1;
  int nextOrderNumber = 1;
  int lastArrivalMs = -100000;
  int idleSinceMs = 0;

  int coins = 0;
  int tips = 0;
  int spent = 0;
  int xp = 0;
  int reputation = 0;
  int served = 0;
  int lost = 0;
  int perfect = 0;
  int discarded = 0;
  int burnt = 0;
  int maxParallel = 0;
  bool finished = false;

  String newId(String prefix) => '$prefix${nextId++}';

  Iterable<CustomerOrder> get openOrders => orders.where((o) => o.isOpen);
  CustomerOrder? order(String? id) => orders.where((o) => o.id == id).firstOrNull;
  CustomerOrder? get activeOrder => order(activeOrderId);
  Pizza? pizza(String? id) => pizzas.where((p) => p.id == id).firstOrNull;
  Pizza? pizzaFor(String? orderId) => pizzas.where((p) => p.orderId == orderId && p.isLive).firstOrNull;
  Pizza? get activePizza => pizzaFor(activeOrderId);

  /// Coins the player can spend on deliveries today.
  int get purse => coins + tips - spent;
  int get customersLeft => pending.length + openOrders.length;

  Json toJson() => {
    'runId': runId,
    'mode': mode.name,
    'level': level.toJson(),
    'effects': effects.values,
    'timeLimitMs': timeLimitMs,
    'seed': seed,
    'raw': raw,
    'prepared': prepared,
    'pending': [for (final o in pending) o.toJson()],
    'clockMs': clockMs,
    'userPaused': userPaused,
    'activeOrderId': activeOrderId,
    'nextId': nextId,
    'nextOrderNumber': nextOrderNumber,
    'lastArrivalMs': lastArrivalMs,
    'idleSinceMs': idleSinceMs,
    'coins': coins,
    'tips': tips,
    'spent': spent,
    'xp': xp,
    'reputation': reputation,
    'served': served,
    'lost': lost,
    'perfect': perfect,
    'discarded': discarded,
    'burnt': burnt,
    'maxParallel': maxParallel,
    'finished': finished,
    'orders': [for (final o in orders) o.toJson()],
    'pizzas': [for (final p in pizzas) p.toJson()],
    'doughRack': [for (final d in doughRack) d.toJson()],
    'tasks': [for (final t in tasks) t.toJson()],
    'ovenQueue': ovenQueue,
    'dough': dough?.toJson(),
  };
}
