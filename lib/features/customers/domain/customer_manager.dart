import 'dart:math' as math;

import '../../../core/constants/tuning.dart';
import '../../ingredients/domain/game_catalog.dart';
import '../../orders/domain/order.dart';
import '../../orders/domain/order_manager.dart';
import '../../restaurant/domain/game_session.dart';

/// Who comes in, how long they wait, and when they go.
class CustomerManager {
  CustomerManager(this._catalog, this._s, this._orders);

  final GameCatalog _catalog;
  final GameSession _s;
  final OrderManager _orders;

  /// Guests still in the shop, including those enjoying their pizza.
  Iterable<CustomerOrder> get present => _s.orders.where((o) => o.isOpen || _s.clockMs - (o.closedAt ?? 0) < Tuning.eatingMs);

  /// Lets the next guest in when it is their time and there is space.
  CustomerOrder? admit() {
    if (_s.pending.isEmpty || present.length >= _s.level.maxWaiting) return null;
    final quiet = _s.openOrders.isEmpty;
    final due = quiet ? math.min(_s.pending.first.arrivalMs, _s.idleSinceMs + Tuning.idleArrivalMs) : _s.pending.first.arrivalMs;
    if (_s.clockMs < due || _s.clockMs - _s.lastArrivalMs < Tuning.minArrivalGapMs) return null;
    final spec = _s.pending.removeAt(0);
    final guest = _catalog.customer(spec.customerId);
    _s.lastArrivalMs = _s.clockMs;
    return _orders.create(spec, _s.rules.patience ? (_s.level.patienceMs * guest.personality.patienceFactor * _s.effects.decor).round() : 0);
  }

  /// Runs down patience and returns guests who gave up. A boxed pizza stops the clock.
  List<CustomerOrder> passTime(int dtMs) {
    final gone = <CustomerOrder>[];
    for (final o in _s.openOrders.toList()) {
      if (o.patienceMs == 0 || o.status == OrderStatus.readyToServe) continue;
      o.patienceLeftMs -= dtMs;
      if (o.patienceLeftMs <= 0) {
        o.patienceLeftMs = 0;
        gone.add(o);
      }
    }
    return gone;
  }
}
