import '../../customers/domain/customer.dart';
import '../../orders/domain/order.dart';
import '../../progression/domain/level_config.dart';
import '../../upgrades/domain/upgrade.dart';
import 'ingredient.dart';

/// All static game data, loaded once.
class GameCatalog {
  GameCatalog({
    required List<Ingredient> ingredients,
    required List<Recipe> recipes,
    required List<CustomerProfile> customers,
    required this.levels,
    required this.challenges,
    required this.upgrades,
  }) : ingredients = {for (final i in ingredients) i.id: i},
       recipes = {for (final r in recipes) r.id: r},
       customers = {for (final c in customers) c.id: c};

  final Map<String, Ingredient> ingredients;
  final Map<String, Recipe> recipes;
  final Map<String, CustomerProfile> customers;
  final List<LevelConfig> levels;
  final List<LevelConfig> challenges;
  final List<Upgrade> upgrades;

  Ingredient ingredient(String id) => ingredients[id]!;
  Recipe recipe(String id) => recipes[id]!;
  CustomerProfile customer(String id) => customers[id]!;
  LevelConfig day(int number) => levels[number - 1];
}

abstract interface class CatalogRepository {
  Future<GameCatalog> load();
}
