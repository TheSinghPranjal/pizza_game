import '../../../core/constants/tuning.dart';
import 'game_catalog.dart';

/// Raw and prepared ledgers. Every change is all or nothing; quantities never go negative.
class IngredientInventoryService {
  IngredientInventoryService(this._catalog, this._raw, this._prepared, {this.storageBonus = 0});

  final GameCatalog _catalog;
  final Map<String, int> _raw;
  final Map<String, int> _prepared;
  final int storageBonus;

  int raw(String id) => _raw[id] ?? 0;
  int prepared(String id) => _prepared[id] ?? 0;

  int capacity(String id) => _catalog.ingredient(id).isSauce ? Tuning.sauceCapacity + storageBonus ~/ 4 : Tuning.pieceCapacity + storageBonus;

  bool hasRoom(String id) => prepared(id) < capacity(id);

  bool isLow(String id) => prepared(id) <= (_catalog.ingredient(id).isSauce ? Tuning.lowSauce : Tuning.lowPieces);

  void addRaw(String id, int n) {
    if (n > 0) _raw[id] = raw(id) + n;
  }

  bool consumeRaw(String id, int n) => _take(_raw, id, n);
  bool consumePrepared(String id, int n) => _take(_prepared, id, n);

  void refundPrepared(String id, int n) {
    if (n > 0) _prepared[id] = prepared(id) + n;
  }

  /// Turns raw stock into prepared stock in one step.
  bool convert(String id, {required int rawCost, required int output}) {
    if (!hasRoom(id) || !consumeRaw(id, rawCost)) return false;
    _prepared[id] = prepared(id) + output;
    return true;
  }

  static bool _take(Map<String, int> ledger, String id, int n) {
    final have = ledger[id] ?? 0;
    if (n < 0 || have < n) return false;
    ledger[id] = have - n;
    return true;
  }
}
