import '../../../core/utilities/json.dart';

enum PizzaSize {
  small(.74),
  medium(.87),
  large(1);

  const PizzaSize(this.scale);

  /// Radius on the board relative to a large pizza.
  final double scale;
}

enum CrustType { thin, regular, thick }

enum BakePreference { light, perfect, wellDone }

enum PizzaHalf { whole, left, right }

enum OrderStatus {
  waiting,
  accepted,
  preparing,
  baking,
  finishing,
  readyToServe,
  served,
  departed;

  bool get isClosed => this == served || this == departed;
}

enum PatienceState { happy, okay, low }

class ToppingRequirement {
  const ToppingRequirement(this.id, this.count, [this.half = PizzaHalf.whole]);

  factory ToppingRequirement.fromJson(Json j) => ToppingRequirement(j['id'], j['count'], PizzaHalf.values.byName(j['half']));

  final String id;
  final int count;
  final PizzaHalf half;

  Json toJson() => {'id': id, 'count': count, 'half': half.name};
}

class Recipe {
  const Recipe({
    required this.id,
    required this.name,
    required this.unlockLevel,
    required this.signature,
    required this.sauce,
    required this.cheese,
    required this.toppings,
  });

  factory Recipe.fromJson(Json j) => Recipe(
    id: j['id'],
    name: j['name'],
    unlockLevel: j['unlockLevel'],
    signature: j['signature'],
    sauce: j['sauce'],
    cheese: j['cheese'],
    toppings: listOf(j['toppings'], ToppingRequirement.fromJson),
  );

  final String id;
  final String name;
  final int unlockLevel;

  /// 0 for normal recipes, else the Chef's Kitchen level that unlocks it.
  final int signature;
  final String sauce;
  final String cheese;
  final List<ToppingRequirement> toppings;

  Iterable<String> get ingredientIds => [sauce, cheese, ...toppings.map((t) => t.id)];
}

/// What a customer wants. Static; written out per order in the level data.
class OrderSpec {
  const OrderSpec({
    required this.customerId,
    required this.recipeId,
    required this.size,
    required this.crust,
    required this.sauceId,
    required this.cheeseId,
    required this.cheeseCount,
    required this.toppings,
    required this.bake,
    required this.sliceCount,
    required this.note,
    required this.value,
    required this.arrivalMs,
    this.isFree = false,
  });

  factory OrderSpec.fromJson(Json j) => OrderSpec(
    customerId: j['customer'],
    recipeId: j['recipe'],
    size: PizzaSize.values.byName(j['size']),
    crust: CrustType.values.byName(j['crust']),
    sauceId: j['sauce'],
    cheeseId: j['cheese'],
    cheeseCount: j['cheeseCount'],
    toppings: listOf(j['toppings'], ToppingRequirement.fromJson),
    bake: BakePreference.values.byName(j['bake']),
    sliceCount: j['sliceCount'],
    note: j['note'],
    value: j['value'],
    arrivalMs: j['arrivalMs'],
    isFree: j['isFree'] ?? false,
  );

  final String customerId;
  final String recipeId;
  final PizzaSize size;
  final CrustType crust;
  final String sauceId;
  final String cheeseId;
  final int cheeseCount;
  final List<ToppingRequirement> toppings;
  final BakePreference bake;
  final int sliceCount;
  final String note;
  final int value;
  final int arrivalMs;

  /// Free Cooking: the guest is happy with anything.
  final bool isFree;

  bool get isHalfAndHalf => toppings.any((t) => t.half != PizzaHalf.whole);
  Iterable<String> get ingredientIds => [sauceId, cheeseId, ...toppings.map((t) => t.id)];

  /// Pieces of [id] the order still expects, counting cheese as an ingredient.
  int required(String id) => (id == cheeseId ? cheeseCount : 0) + toppings.where((t) => t.id == id).fold(0, (s, t) => s + t.count);

  Json toJson() => {
    'customer': customerId,
    'recipe': recipeId,
    'size': size.name,
    'crust': crust.name,
    'sauce': sauceId,
    'cheese': cheeseId,
    'cheeseCount': cheeseCount,
    'toppings': [for (final t in toppings) t.toJson()],
    'bake': bake.name,
    'sliceCount': sliceCount,
    'note': note,
    'value': value,
    'arrivalMs': arrivalMs,
    'isFree': isFree,
  };
}

/// A live ticket.
class CustomerOrder {
  CustomerOrder({
    required this.id,
    required this.orderNumber,
    required this.spec,
    required this.createdAt,
    required this.patienceMs,
    double? patienceLeftMs,
    this.status = OrderStatus.waiting,
    this.closedAt,
    this.satisfaction,
    this.earned = 0,
  }) : patienceLeftMs = patienceLeftMs ?? patienceMs.toDouble();

  factory CustomerOrder.fromJson(Json j) => CustomerOrder(
    id: j['id'],
    orderNumber: j['orderNumber'],
    spec: OrderSpec.fromJson((j['spec'] as Map).cast()),
    createdAt: j['createdAt'],
    patienceMs: j['patienceMs'],
    patienceLeftMs: (j['patienceLeftMs'] as num).toDouble(),
    status: OrderStatus.values.byName(j['status']),
    closedAt: j['closedAt'],
    satisfaction: (j['satisfaction'] as num?)?.toDouble(),
    earned: j['earned'],
  );

  final String id;
  final int orderNumber;
  final OrderSpec spec;
  final int createdAt;

  /// Zero means this guest never loses patience.
  final int patienceMs;
  double patienceLeftMs;
  OrderStatus status;
  int? closedAt;
  double? satisfaction;
  int earned;

  bool get isOpen => !status.isClosed;
  double get patience => patienceMs == 0 ? 1 : (patienceLeftMs / patienceMs).clamp(0, 1);
  PatienceState get patienceState => patience > .55
      ? PatienceState.happy
      : patience > .25
      ? PatienceState.okay
      : PatienceState.low;

  Json toJson() => {
    'id': id,
    'orderNumber': orderNumber,
    'spec': spec.toJson(),
    'createdAt': createdAt,
    'patienceMs': patienceMs,
    'patienceLeftMs': patienceLeftMs,
    'status': status.name,
    'closedAt': closedAt,
    'satisfaction': satisfaction,
    'earned': earned,
  };
}
