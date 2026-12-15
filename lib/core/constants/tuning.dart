/// Gameplay numbers in one place.
abstract final class Tuning {
  static const bakeMs = 14000;
  static const lightFrom = 0.6, perfectFrom = 1.0, wellDoneFrom = 1.6, burntFrom = 2.4;
  static const lightReady = 0.65, perfectReady = 1.02, wellDoneReady = 1.65;

  static const pieceCapacity = 24, sauceCapacity = 6, doughCapacity = 3;
  static const lowPieces = 4, lowSauce = 1;

  static const sauceGrid = 14;
  static const sauceRadius = 0.86, sauceBrush = 0.26, goodCoverage = 0.85;
  static const toppingRadius = 0.80;
  static const maxPlacements = 70;

  static const eatingMs = 3200, minArrivalGapMs = 2500, idleArrivalMs = 5000;
  static const restockUnits = 3, deliveryMs = 5000, freeDeliveryMs = 12000;
}
