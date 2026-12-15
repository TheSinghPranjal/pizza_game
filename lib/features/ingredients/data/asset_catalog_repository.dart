import 'dart:convert';

import 'package:flutter/services.dart';

import '../../../core/utilities/json.dart';
import '../../customers/domain/customer.dart';
import '../../orders/domain/order.dart';
import '../../progression/domain/level_config.dart';
import '../../upgrades/domain/upgrade.dart';
import '../domain/game_catalog.dart';
import '../domain/ingredient.dart';

class AssetCatalogRepository implements CatalogRepository {
  const AssetCatalogRepository([this._read]);

  /// Overrides where files come from, for tests.
  final Future<String> Function(String path)? _read;

  @override
  Future<GameCatalog> load() async {
    Future<Object?> doc(String path) async => jsonDecode(await (_read ?? rootBundle.loadString)('assets/data/$path'));
    final people = ((await doc('customers/customers.json')) as Map).cast<String, dynamic>();
    final kinds = {
      for (final e in (people['personalities'] as Map).cast<String, dynamic>().entries) e.key: Personality.fromJson(e.key, (e.value as Map).cast()),
    };
    return GameCatalog(
      ingredients: listOf(await doc('ingredients/ingredients.json'), Ingredient.fromJson),
      recipes: listOf(await doc('recipes/recipes.json'), Recipe.fromJson),
      customers: listOf(
        people['customers'],
        (Json j) => CustomerProfile(
          id: j['id'],
          name: j['name'],
          personality: kinds[j['personality']]!,
          unlockLevel: j['unlockLevel'],
          greeting: j['greeting'],
          thanks: j['thanks'],
          notQuite: j['notQuite'],
        ),
      ),
      levels: listOf(await doc('levels/levels.json'), LevelConfig.fromJson),
      challenges: listOf(await doc('levels/challenges.json'), LevelConfig.fromJson),
      upgrades: listOf(await doc('upgrades/upgrades.json'), Upgrade.fromJson),
    );
  }
}
