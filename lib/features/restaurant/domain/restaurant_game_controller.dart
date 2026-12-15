import 'dart:math';

import '../../../core/constants/tuning.dart';
import '../../../core/errors/action_result.dart';
import '../../customers/domain/customer_manager.dart';
import '../../ingredients/domain/game_catalog.dart';
import '../../ingredients/domain/ingredient.dart';
import '../../ingredients/domain/ingredient_inventory_service.dart';
import '../../kitchen/domain/kitchen_task.dart';
import '../../kitchen/domain/kitchen_task_manager.dart';
import '../../kitchen/domain/preparation_service.dart';
import '../../orders/domain/order.dart';
import '../../orders/domain/order_factory.dart';
import '../../orders/domain/order_manager.dart';
import '../../orders/domain/serving_service.dart';
import '../../oven/domain/oven_manager.dart';
import '../../pizza_builder/domain/pizza.dart';
import '../../pizza_builder/domain/pizza_builder_service.dart';
import '../../progression/domain/reward_manager.dart';
import 'game_event.dart';
import 'game_session.dart';

/// The single entry point for player commands and the only place the clock moves.
///
/// Everything here is synchronous. [revision] changes whenever widgets should rebuild;
/// smooth progress is read from the clock instead.
class RestaurantGameController {
  RestaurantGameController(this.catalog, this.session, {this.day = 100}) {
    tasks = KitchenTaskManager(session.tasks);
    inventory = IngredientInventoryService(catalog, session.raw, session.prepared, storageBonus: session.effects.storageBonus);
    orders = OrderManager(session);
    customers = CustomerManager(catalog, session, orders);
    preparation = PreparationService(catalog, session, inventory, tasks);
    dough = DoughPreparationService(preparation);
    cheese = CheesePreparationService(preparation);
    vegetables = VegetablePreparationService(preparation);
    sauces = SaucePreparationService(preparation);
    builder = PizzaBuilderService(catalog, session, inventory);
    oven = OvenManager(session, tasks);
  }

  final GameCatalog catalog;
  final GameSession session;

  /// Highest unlocked day; endless modes use it to pick recipes.
  final int day;

  late final KitchenTaskManager tasks;
  late final IngredientInventoryService inventory;
  late final OrderManager orders;
  late final CustomerManager customers;
  late final PreparationService preparation;
  late final DoughPreparationService dough;
  late final CheesePreparationService cheese;
  late final VegetablePreparationService vegetables;
  late final SaucePreparationService sauces;
  late final PizzaBuilderService builder;
  late final OvenManager oven;
  final ServingService serving = const ServingService();

  int revision = 0;
  ServeOutcome? lastOutcome;
  final List<GameEvent> _events = [];

  int get now => session.clockMs;
  bool get isRunning => !session.userPaused && !session.finished;

  List<GameEvent> drainEvents() {
    final out = List.of(_events);
    _events.clear();
    return out;
  }

  void _emit(GameEventType t, {String? id, double value = 0, String? message}) => _events.add(GameEvent(t, id: id, value: value, message: message));

  /// Publishes a command's effect: an event on success, a friendly note on refusal.
  ActionResult _done(ActionResult r, GameEventType type, {String? id, double value = 0}) {
    if (r.ok) {
      _emit(type, id: id, value: value);
      revision++;
      _trackParallel();
    } else {
      _emit(GameEventType.refused, message: r.message);
    }
    return r;
  }

  static const _closed = ActionResult.refused('The kitchen is paused');

  // ---- Time -----------------------------------------------------------------

  void tick(int dtMs) {
    if (!isRunning || dtMs <= 0) return;
    final present = customers.present.length;
    session.clockMs += dtMs;
    for (final t in tasks.tick(now)) {
      if (t.taskType == TaskType.delivery) {
        _receive(t);
      } else {
        _emit(t.taskType == TaskType.bake ? GameEventType.ovenReady : GameEventType.taskReady, id: t.pizzaId ?? t.ingredientId);
      }
      revision++;
    }
    for (final o in customers.passTime(dtMs)) {
      _depart(o);
    }
    if (session.openOrders.isNotEmpty) session.idleSinceMs = now;
    _topUpOrders();
    final guest = customers.admit();
    if (guest != null) {
      _emit(GameEventType.customerArrived, id: guest.id);
      revision++;
    }
    if (customers.present.length != present) revision++;
    _checkDayEnd();
  }

  void _topUpOrders() {
    if (!session.rules.endless || session.pending.isNotEmpty) return;
    final last = session.orders.lastOrNull;
    session.pending.add(
      OrderFactory(catalog).next(
        Random(session.seed + session.nextOrderNumber * 31),
        day,
        session.effects.kitchenLevel,
        arrivalMs: now + (session.mode == GameMode.freeCooking ? 500 : 14000),
        free: session.mode == GameMode.freeCooking,
        avoidCustomer: last?.spec.customerId,
      ),
    );
  }

  void _depart(CustomerOrder o) {
    final p = session.pizzaFor(o.id);
    if (p != null) {
      oven.forget(p);
      p.stage = PizzaStage.discarded;
    }
    orders.close(o, OrderStatus.departed);
    session.lost++;
    _emit(GameEventType.customerLeft, id: o.id);
    revision++;
  }

  void _checkDayEnd() {
    final limit = session.timeLimitMs;
    final out = limit != null && now >= limit;
    final empty = !session.rules.endless && session.pending.isEmpty && customers.present.isEmpty;
    if (out || empty) finishDay();
  }

  /// Ends the day. Also how endless modes are closed.
  void finishDay() {
    if (session.finished) return;
    session.finished = true;
    _emit(GameEventType.dayFinished);
    revision++;
  }

  DayResult get result => serving.rewards.forDay(session);

  /// Applies time spent outside the app, once, unless the player had paused.
  void returnFromAway(int awayMs) {
    if (session.userPaused || session.finished) return;
    tasks.skipAhead(awayMs, now);
    revision++;
  }

  void setPaused(bool paused) {
    if (session.userPaused == paused) return;
    session.userPaused = paused;
    revision++;
  }

  void _trackParallel() {
    final busy = tasks.open
        .where((t) => t.taskType != TaskType.delivery && (t.step.type.isTimed || t.stepIndex > 0 || t.stepWork > 0 || t.taskType == TaskType.dough))
        .length;
    final building = session.pizzas.where((p) => p.stage == PizzaStage.assembling).isEmpty ? 0 : 1;
    session.maxParallel = max(session.maxParallel, busy + building);
  }

  // ---- Orders ---------------------------------------------------------------

  ActionResult acceptOrder(String id) => !isRunning ? _closed : _done(orders.accept(id), GameEventType.orderAccepted, id: id);

  ActionResult selectOrder(String id) {
    final r = orders.select(id);
    if (r.ok) revision++;
    return r;
  }

  // ---- Preparation ----------------------------------------------------------

  ActionResult startPreparation(String ingredientId) =>
      !isRunning ? _closed : _done(preparation.start(ingredientId), GameEventType.itemAdded, id: ingredientId);

  ActionResult chop(StationId station) => _worked(preparation.current(station), () => vegetables.chop(station), GameEventType.chopped);
  ActionResult grate(double passes) => _worked(preparation.current(StationId.cheese), () => cheese.grate(passes), GameEventType.grated);
  ActionResult stir(double turns) => _worked(preparation.current(StationId.sauce), () => sauces.stir(turns), GameEventType.stirred);
  ActionResult addSauceItem(String id) => !isRunning ? _closed : _done(sauces.addItem(id), GameEventType.itemAdded, id: id);

  ActionResult _worked(KitchenTask? before, KitchenTask? Function() work, GameEventType event) {
    if (!isRunning || before == null) return _closed;
    final step = before.stepIndex, t = work();
    if (t == null) return const ActionResult.refused('Not now');
    _emit(event, id: t.ingredientId, value: t.progress(now));
    if (t.status == TaskStatus.completed) {
      _emit(GameEventType.stockCollected, id: t.ingredientId, value: t.outputQuantity.toDouble());
    } else if (t.stepIndex != step) {
      _emit(GameEventType.stepDone, id: t.ingredientId);
    }
    revision++;
    _trackParallel();
    return const ActionResult.done();
  }

  ActionResult collect(StationId station) {
    final t = preparation.current(station);
    if (!isRunning || t == null) return _closed;
    return _done(preparation.collect(t), GameEventType.stockCollected, id: t.ingredientId, value: t.outputQuantity.toDouble());
  }

  ActionResult cancelPreparation(StationId station) => _done(preparation.cancel(station), GameEventType.removed);

  ActionResult takeDough() => !isRunning ? _closed : _done(dough.begin(), GameEventType.basePlaced);

  void rollDough(double dx, double dy) {
    if (!isRunning || session.dough == null) return;
    final size = session.dough!.size;
    dough.roll(dx, dy);
    _emit(GameEventType.doughRolled, value: session.dough!.size != size ? 1 : 0);
    revision++;
  }

  bool tossDough() {
    if (!isRunning || !dough.toss()) return false;
    _emit(GameEventType.doughTossed);
    revision++;
    return true;
  }

  void setCrust(CrustType c) {
    dough.setCrust(c);
    revision++;
  }

  ActionResult confirmDough() => !isRunning ? _closed : _done(dough.confirm(), GameEventType.doughReady);

  // ---- Stock ----------------------------------------------------------------

  static String deliveryKey(String id) => 'pantry:$id';
  KitchenTask? deliveryOf(String id) => tasks.at(deliveryKey(id));
  int restockCost(String id) => session.mode == GameMode.freeCooking || session.mode == GameMode.relaxed ? 0 : catalog.ingredient(id).restockCost;

  /// Orders more raw stock. Without enough coins it is free but slower, so a day can always continue.
  ActionResult restock(String id) {
    if (!isRunning) return _closed;
    if (deliveryOf(id) != null) return _done(const ActionResult.refused('Already on its way'), GameEventType.refused);
    final cost = restockCost(id), paid = session.purse >= cost;
    if (paid) session.spent += cost;
    tasks.start(
      KitchenTask(
        taskId: session.newId('t'),
        stationKey: deliveryKey(id),
        station: StationId.pantry,
        taskType: TaskType.delivery,
        ingredientId: id,
        steps: [PrepStep(StepType.deliver, durationMs: paid ? Tuning.deliveryMs : Tuning.freeDeliveryMs)],
        outputQuantity: Tuning.restockUnits,
        startedAt: now,
      ),
    );
    return _done(const ActionResult.done(), GameEventType.itemAdded, id: id);
  }

  void _receive(KitchenTask t) {
    if (!tasks.complete(t)) return;
    inventory.addRaw(t.ingredientId!, t.outputQuantity);
    _emit(GameEventType.delivered, id: t.ingredientId, value: t.outputQuantity.toDouble());
  }

  // ---- Pizza ----------------------------------------------------------------

  ActionResult _onPizza(GameEventType event, ActionResult Function(Pizza p, CustomerOrder o) f, {String? id}) {
    if (!isRunning) return _closed;
    final o = session.activeOrder, p = session.activePizza;
    if (o == null) return _done(const ActionResult.refused('Take an order first'), event);
    if (p == null) return _done(const ActionResult.refused('Place a dough base first'), event);
    final r = _done(f(p, o), event, id: id ?? p.id);
    if (r.ok) orders.sync(o);
    return r;
  }

  ActionResult placeBase(String doughId) {
    if (!isRunning) return _closed;
    final o = session.activeOrder;
    if (o == null) return _done(const ActionResult.refused('Take an order first'), GameEventType.refused);
    final r = _done(builder.placeBase(o.id, doughId), GameEventType.basePlaced);
    if (r.ok) orders.sync(o);
    return r;
  }

  ActionResult spreadSauce(String sauceId, double x, double y) {
    final p = session.activePizza;
    if (!isRunning || p == null) return _closed;
    final r = builder.spreadSauce(p, sauceId, x, y);
    if (r.ok && r.message == null) return r; // Nothing new was covered.
    return _done(r, GameEventType.sauceSpread, id: sauceId, value: p.sauceCoverage);
  }

  GameEventType _placeEvent(String id) => catalog.ingredient(id).isCheese ? GameEventType.cheeseSprinkled : GameEventType.toppingPlaced;

  ActionResult placeIngredient(String id, double x, double y) => _onPizza(_placeEvent(id), (p, _) => builder.place(p, id, x, y), id: id);
  ActionResult autoPlace(String id) => _onPizza(_placeEvent(id), (p, o) => builder.autoPlace(p, id, o.spec, session.effects.assemblyPieces), id: id);
  ActionResult movePlacement(int placementId, double x, double y) => _onPizza(GameEventType.toppingPlaced, (p, _) => builder.move(p, placementId, x, y));
  ActionResult removePlacement(int placementId) => _onPizza(GameEventType.removed, (p, _) => builder.remove(p, placementId));
  ActionResult undo() => _onPizza(GameEventType.removed, (p, _) => builder.undo(p));
  ActionResult sendToOven() => _onPizza(GameEventType.ovenLoaded, (p, _) => oven.load(p));
  ActionResult planSlices(int n) => _onPizza(GameEventType.itemAdded, (p, _) => builder.planSlices(p, n));
  ActionResult cutPizza() => _onPizza(GameEventType.pizzaCut, (p, _) => builder.cut(p));
  ActionResult boxPizza() => _onPizza(GameEventType.pizzaBoxed, (p, _) => builder.box(p));

  ActionResult discardPizza() => _onPizza(GameEventType.removed, (p, _) {
    final r = builder.discard(p);
    if (r.ok) session.discarded++;
    return r;
  });

  /// Takes a pizza out and shows its own ticket, so it cannot be confused with another.
  ActionResult removeFromOven(String pizzaId) {
    final p = session.pizza(pizzaId);
    if (!isRunning || p == null) return _closed;
    final r = _done(oven.remove(p), GameEventType.ovenUnloaded, id: pizzaId);
    if (r.ok) {
      for (final o in session.openOrders) {
        orders.sync(o);
      }
      session.activeOrderId = p.orderId;
    }
    return r;
  }

  ActionResult servePizza(String pizzaId, String orderId) {
    final p = session.pizza(pizzaId), o = session.order(orderId);
    if (!isRunning || p == null || o == null) return _closed;
    final allowed = serving.canServe(p, o);
    if (!allowed.ok) return _done(allowed, GameEventType.refused);
    final guest = catalog.customer(o.spec.customerId).personality;
    final out = lastOutcome = serving.judge(p, o, guest, decor: session.effects.decor);
    p.stage = PizzaStage.served;
    orders.close(o, OrderStatus.served);
    o
      ..satisfaction = out.satisfaction
      ..earned = out.reward.coins + out.reward.tip;
    session
      ..coins += out.reward.coins
      ..tips += out.reward.tip
      ..xp += out.reward.xp
      ..reputation += out.reward.reputation
      ..served += 1
      ..idleSinceMs = now;
    if (out.isPerfect) session.perfect++;
    return _done(const ActionResult.done(), GameEventType.customerServed, id: orderId, value: out.satisfaction);
  }
}
