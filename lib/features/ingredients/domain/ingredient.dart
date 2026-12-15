import '../../../core/utilities/json.dart';

enum IngredientCategory { vegetable, meat, seafood, cheese, sauce, dough }

enum StationId { dough, cheese, vegetable, sauce, meat, pantry, oven, cutting }

enum StepType {
  add,
  stir,
  grate,
  chop,
  roll,
  cook,
  simmer,
  drain,
  bake,
  deliver;

  /// Timed steps advance with the clock; the others need the player's hands.
  bool get isTimed => switch (this) {
    cook || simmer || drain || bake || deliver => true,
    _ => false,
  };
}

enum CutPattern { none, slice, ring, dice, strip, pluck, shred }

class PrepStep {
  const PrepStep(this.type, {this.work = 0, this.durationMs = 0, this.items = const []});

  factory PrepStep.fromJson(Json j) => PrepStep(
    StepType.values.byName(j['type']),
    work: (j['work'] as num? ?? 0).toDouble(),
    durationMs: j['durationMs'] as int? ?? 0,
    items: (j['items'] as List? ?? const []).cast<String>(),
  );

  final StepType type;
  final double work;
  final int durationMs;
  final List<String> items;

  Json toJson() => {'type': type.name, 'work': work, 'durationMs': durationMs, 'items': items};
}

class PreparationRecipe {
  const PreparationRecipe({required this.station, required this.rawCost, required this.outputQuantity, required this.cutPattern, required this.steps});

  factory PreparationRecipe.fromJson(Json j) => PreparationRecipe(
    station: StationId.values.byName(j['station']),
    rawCost: j['rawCost'] as int,
    outputQuantity: j['outputQuantity'] as int,
    cutPattern: CutPattern.values.byName(j['cutPattern']),
    steps: listOf(j['steps'], PrepStep.fromJson),
  );

  final StationId station;
  final int rawCost;
  final int outputQuantity;
  final CutPattern cutPattern;
  final List<PrepStep> steps;

  int get preparationDurationMs => steps.fold(0, (s, e) => s + e.durationMs);
}

class Ingredient {
  const Ingredient({required this.id, required this.name, required this.category, required this.unlockLevel, required this.restockCost, required this.prep});

  factory Ingredient.fromJson(Json j) => Ingredient(
    id: j['id'],
    name: j['name'],
    category: IngredientCategory.values.byName(j['category']),
    unlockLevel: j['unlockLevel'],
    restockCost: j['restockCost'],
    prep: PreparationRecipe.fromJson((j['prep'] as Map).cast()),
  );

  final String id;
  final String name;
  final IngredientCategory category;
  final int unlockLevel;
  final int restockCost;
  final PreparationRecipe prep;

  bool get isSauce => category == IngredientCategory.sauce;
  bool get isCheese => category == IngredientCategory.cheese;
  bool get isDough => category == IngredientCategory.dough;

  String get rawAsset => 'assets/images/ingredients/raw/$id.webp';
  String get bowlAsset => 'assets/images/ingredients/bowls/$id.webp';

  /// Cheese and sauce are painted directly on the pizza, so they have no piece art.
  String? get preparedAsset => isSauce || isCheese || isDough ? null : 'assets/images/ingredients/prepared/$id.webp';
  String? get cookedAsset => isSauce || isCheese || isDough ? null : 'assets/images/ingredients/cooked/$id.webp';
}
