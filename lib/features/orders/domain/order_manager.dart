import '../../../core/errors/action_result.dart';
import '../../pizza_builder/domain/pizza.dart';
import '../../restaurant/domain/game_session.dart';
import 'order.dart';

/// Tickets, which one is active, and their status. Does not judge pizzas.
class OrderManager {
  OrderManager(this._s);

  final GameSession _s;

  CustomerOrder create(OrderSpec spec, int patienceMs) {
    final o = CustomerOrder(id: _s.newId('o'), orderNumber: _s.nextOrderNumber++, spec: spec, createdAt: _s.clockMs, patienceMs: patienceMs);
    _s.orders.add(o);
    return o;
  }

  ActionResult accept(String id) {
    final o = _s.order(id);
    if (o == null || !o.isOpen) return const ActionResult.refused('This guest has left');
    if (o.status != OrderStatus.waiting) return select(id);
    o.status = OrderStatus.accepted;
    _s.activeOrderId = id;
    return const ActionResult.done();
  }

  ActionResult select(String id) {
    final o = _s.order(id);
    if (o == null || !o.isOpen) return const ActionResult.refused('This guest has left');
    if (o.status == OrderStatus.waiting) return const ActionResult.refused('Take the order first');
    _s.activeOrderId = id;
    return const ActionResult.done();
  }

  /// Moves a ticket to the status its pizza implies.
  void sync(CustomerOrder o) {
    if (!o.isOpen || o.status == OrderStatus.waiting) return;
    o.status = switch (_s.pizzaFor(o.id)?.stage) {
      PizzaStage.assembling => OrderStatus.preparing,
      PizzaStage.waitingForOven || PizzaStage.baking => OrderStatus.baking,
      PizzaStage.cutting => OrderStatus.finishing,
      PizzaStage.boxed => OrderStatus.readyToServe,
      _ => OrderStatus.accepted,
    };
  }

  void close(CustomerOrder o, OrderStatus status) {
    o
      ..status = status
      ..closedAt = _s.clockMs;
    if (_s.activeOrderId == o.id) {
      _s.activeOrderId = _s.openOrders.where((e) => e.status != OrderStatus.waiting).firstOrNull?.id;
    }
  }
}
