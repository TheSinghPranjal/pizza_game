import '../../../core/utilities/json.dart';
import '../../ingredients/domain/ingredient.dart';

enum TaskStatus { idle, inProgress, paused, ready, completed, cancelled }

enum TaskType { preparation, dough, bake, delivery }

/// One job at one station. Progress of timed steps is always derived from the clock.
class KitchenTask {
  KitchenTask({
    required this.taskId,
    required this.stationKey,
    required this.station,
    required this.taskType,
    required this.steps,
    required this.startedAt,
    this.ingredientId,
    this.orderId,
    this.pizzaId,
    this.outputQuantity = 0,
    this.status = TaskStatus.inProgress,
    this.stepIndex = 0,
    this.stepWork = 0,
    int? stepStartedAt,
    this.pausedAt,
    this.completionTimestamp,
    List<String>? addedItems,
  }) : stepStartedAt = stepStartedAt ?? startedAt,
       addedItems = addedItems ?? [];

  factory KitchenTask.fromJson(Json j) => KitchenTask(
    taskId: j['taskId'],
    stationKey: j['stationKey'],
    station: StationId.values.byName(j['station']),
    taskType: TaskType.values.byName(j['taskType']),
    steps: listOf(j['steps'], PrepStep.fromJson),
    startedAt: j['startedAt'],
    ingredientId: j['ingredientId'],
    orderId: j['orderId'],
    pizzaId: j['pizzaId'],
    outputQuantity: j['outputQuantity'],
    status: TaskStatus.values.byName(j['status']),
    stepIndex: j['stepIndex'],
    stepWork: (j['stepWork'] as num).toDouble(),
    stepStartedAt: j['stepStartedAt'],
    pausedAt: j['pausedAt'],
    completionTimestamp: j['completionTimestamp'],
    addedItems: (j['addedItems'] as List).cast<String>().toList(),
  );

  final String taskId;

  /// Unique place in the kitchen, such as `vegetable` or `oven:1:0`.
  final String stationKey;
  final StationId station;
  final TaskType taskType;
  final List<PrepStep> steps;
  final int startedAt;
  final String? ingredientId;
  final String? orderId;
  final String? pizzaId;
  final int outputQuantity;
  TaskStatus status;
  int stepIndex;
  double stepWork;
  int stepStartedAt;
  int? pausedAt;
  int? completionTimestamp;
  final List<String> addedItems;

  bool get isOpen => status == TaskStatus.inProgress || status == TaskStatus.paused || status == TaskStatus.ready;
  PrepStep get step => steps[stepIndex.clamp(0, steps.length - 1)];
  bool get isRunningTimer => status == TaskStatus.inProgress && step.type.isTimed;
  int get duration => steps.fold(0, (s, e) => s + e.durationMs);
  int get stepDueAt => stepStartedAt + step.durationMs;
  int elapsedInStep(int now) => (pausedAt ?? now) - stepStartedAt;

  double stepProgress(int now) {
    if (status == TaskStatus.ready || status == TaskStatus.completed) return 1;
    final s = step;
    if (s.type.isTimed) return s.durationMs == 0 ? 1 : (elapsedInStep(now) / s.durationMs).clamp(0.0, 1.0);
    return s.work == 0 ? 1 : (stepWork / s.work).clamp(0.0, 1.0);
  }

  double progress(int now) =>
      status == TaskStatus.ready || status == TaskStatus.completed ? 1 : ((stepIndex + stepProgress(now)) / steps.length).clamp(0.0, 1.0);

  Json toJson() => {
    'taskId': taskId,
    'stationKey': stationKey,
    'station': station.name,
    'taskType': taskType.name,
    'steps': [for (final s in steps) s.toJson()],
    'startedAt': startedAt,
    'ingredientId': ingredientId,
    'orderId': orderId,
    'pizzaId': pizzaId,
    'outputQuantity': outputQuantity,
    'status': status.name,
    'stepIndex': stepIndex,
    'stepWork': stepWork,
    'stepStartedAt': stepStartedAt,
    'pausedAt': pausedAt,
    'completionTimestamp': completionTimestamp,
    'addedItems': addedItems,
  };
}
