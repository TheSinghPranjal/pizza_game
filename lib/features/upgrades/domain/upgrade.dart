import '../../../core/utilities/json.dart';

class Upgrade {
  const Upgrade(this.id, this.name, this.text, this.icon, this.unlockDay, this.costs, this.effects);

  factory Upgrade.fromJson(Json j) => Upgrade(j['id'], j['name'], j['text'], j['icon'], j['unlockDay'], (j['costs'] as List).cast<int>(), [
    for (final e in j['effects'] as List) (e as num).toDouble(),
  ]);

  final String id;
  final String name;
  final String text;
  final String icon;
  final int unlockDay;
  final List<int> costs;

  /// Effect value at each owned level, starting with level 0.
  final List<double> effects;

  int get maxLevel => costs.length;
}

/// Upgrade effects resolved to numbers. Captured when a day starts.
class UpgradeEffects {
  const UpgradeEffects([this.values = const {}]);

  factory UpgradeEffects.resolve(Iterable<Upgrade> all, Map<String, int> owned) =>
      UpgradeEffects({for (final u in all) u.id: u.effects[(owned[u.id] ?? 0).clamp(0, u.effects.length - 1)]});

  factory UpgradeEffects.fromJson(Json j) => UpgradeEffects({for (final e in j.entries) e.key: (e.value as num).toDouble()});

  final Map<String, double> values;
  double _v(String id, double base) => values[id] ?? base;

  double get ovenSpeed => _v('oven_speed', 1);
  int get ovenSlots => _v('oven_slots', 1).round();
  int get ovenCount => _v('oven_count', 1).round();
  double get doughSpeed => _v('dough', 1);
  double get cheeseYield => _v('grater', 1);
  double get chopPower => _v('knife', 1);
  int get sauceBonus => _v('sauce', 0).round();
  int get storageBonus => _v('storage', 0).round();
  int get assemblyPieces => _v('assembly', 1).round();
  double get decor => _v('decor', 1);
  int get kitchenLevel => _v('kitchen', 0).round();
}
