enum GameEventType {
  customerArrived,
  orderAccepted,
  customerServed,
  customerLeft,
  stepDone,
  taskReady,
  stockCollected,
  delivered,
  doughRolled,
  doughTossed,
  doughReady,
  basePlaced,
  sauceSpread,
  cheeseSprinkled,
  toppingPlaced,
  removed,
  chopped,
  grated,
  stirred,
  itemAdded,
  ovenLoaded,
  ovenReady,
  ovenUnloaded,
  pizzaCut,
  pizzaBoxed,
  refused,
  dayFinished,
}

/// Something that just happened. Drives sound, haptics and effects only.
class GameEvent {
  const GameEvent(this.type, {this.id, this.value = 0, this.message});

  final GameEventType type;
  final String? id;
  final double value;
  final String? message;
}
