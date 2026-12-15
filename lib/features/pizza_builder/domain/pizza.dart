import '../../../core/constants/tuning.dart';
import '../../../core/utilities/json.dart';
import '../../orders/domain/order.dart';

enum PizzaStage { assembling, waitingForOven, baking, cutting, boxed, served, discarded }

class DoughBase {
  const DoughBase(this.id, this.size, this.crust, this.shapeQuality);

  factory DoughBase.fromJson(Json j) =>
      DoughBase(j['id'], PizzaSize.values.byName(j['size']), CrustType.values.byName(j['crust']), (j['shapeQuality'] as num).toDouble());

  final String id;
  final PizzaSize size;
  final CrustType crust;
  final double shapeQuality;

  Json toJson() => {'id': id, 'size': size.name, 'crust': crust.name, 'shapeQuality': shapeQuality};
}

/// One piece on the pizza. Coordinates are in a unit disc; x < 0 is the left half.
class Placement {
  Placement(this.id, this.ingredientId, this.x, this.y, this.rotation);

  factory Placement.fromJson(Json j) =>
      Placement(j['id'], j['ingredientId'], (j['x'] as num).toDouble(), (j['y'] as num).toDouble(), (j['rotation'] as num).toDouble());

  final int id;
  final String ingredientId;
  double x;
  double y;
  final double rotation;

  Json toJson() => {'id': id, 'ingredientId': ingredientId, 'x': x, 'y': y, 'rotation': rotation};
}

class Pizza {
  Pizza({
    required this.id,
    required this.orderId,
    required this.size,
    required this.crust,
    required this.shapeQuality,
    this.sauceId,
    Set<int>? sauceCells,
    List<Placement>? placements,
    List<int>? history,
    this.stage = PizzaStage.assembling,
    this.bakeLevel = 0,
    this.plannedSlices = 0,
    this.cuts = 0,
    this.revision = 0,
  }) : sauceCells = sauceCells ?? {},
       placements = placements ?? [],
       history = history ?? [];

  factory Pizza.fromJson(Json j) => Pizza(
    id: j['id'],
    orderId: j['orderId'],
    size: PizzaSize.values.byName(j['size']),
    crust: CrustType.values.byName(j['crust']),
    shapeQuality: (j['shapeQuality'] as num).toDouble(),
    sauceId: j['sauceId'],
    sauceCells: (j['sauceCells'] as List).cast<int>().toSet(),
    placements: listOf(j['placements'], Placement.fromJson),
    history: (j['history'] as List).cast<int>().toList(),
    stage: PizzaStage.values.byName(j['stage']),
    bakeLevel: (j['bakeLevel'] as num).toDouble(),
    plannedSlices: j['plannedSlices'],
    cuts: j['cuts'],
    revision: j['revision'],
  );

  final String id;
  final String orderId;
  final PizzaSize size;
  final CrustType crust;
  final double shapeQuality;
  String? sauceId;
  final Set<int> sauceCells;
  final List<Placement> placements;

  /// Undo stack: a placement ID, or [sauceEdit].
  final List<int> history;
  PizzaStage stage;
  double bakeLevel;
  int plannedSlices;
  int cuts;

  /// Bumped on each visible change so painters know when to redraw.
  int revision;

  static const sauceEdit = -1;

  static final Set<int> sauceArea = {
    for (var i = 0; i < Tuning.sauceGrid * Tuning.sauceGrid; i++)
      if (_d2(cellCentre(i)) <= Tuning.sauceRadius * Tuning.sauceRadius) i,
  };

  static double _d2((double, double) p) => p.$1 * p.$1 + p.$2 * p.$2;

  static (double, double) cellCentre(int i) {
    const n = Tuning.sauceGrid;
    return ((i % n + .5) / n * 2 - 1, (i ~/ n + .5) / n * 2 - 1);
  }

  double get sauceCoverage => sauceCells.length / sauceArea.length;
  int get sliceCount => cuts * 2;
  bool get isFullyCut => plannedSlices > 0 && sliceCount >= plannedSlices;
  bool get isLive => stage != PizzaStage.served && stage != PizzaStage.discarded;
  int countOf(String ingredientId) => placements.where((p) => p.ingredientId == ingredientId).length;

  Json toJson() => {
    'id': id,
    'orderId': orderId,
    'size': size.name,
    'crust': crust.name,
    'shapeQuality': shapeQuality,
    'sauceId': sauceId,
    'sauceCells': sauceCells.toList(),
    'placements': [for (final p in placements) p.toJson()],
    'history': history,
    'stage': stage.name,
    'bakeLevel': bakeLevel,
    'plannedSlices': plannedSlices,
    'cuts': cuts,
    'revision': revision,
  };
}
