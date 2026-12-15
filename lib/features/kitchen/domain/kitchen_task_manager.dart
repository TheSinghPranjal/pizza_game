import 'kitchen_task.dart';

/// The only code that changes a task's status. Knows nothing about ingredients.
class KitchenTaskManager {
  KitchenTaskManager(this._tasks);

  final List<KitchenTask> _tasks;

  static const _allowed = {
    TaskStatus.idle: {TaskStatus.inProgress},
    TaskStatus.inProgress: {TaskStatus.paused, TaskStatus.ready, TaskStatus.cancelled},
    TaskStatus.paused: {TaskStatus.inProgress, TaskStatus.cancelled},
    TaskStatus.ready: {TaskStatus.completed},
    TaskStatus.completed: <TaskStatus>{},
    TaskStatus.cancelled: <TaskStatus>{},
  };

  Iterable<KitchenTask> get open => _tasks.where((t) => t.isOpen);

  KitchenTask? at(String stationKey) => open.where((t) => t.stationKey == stationKey).firstOrNull;
  KitchenTask? byId(String id) => _tasks.where((t) => t.taskId == id).firstOrNull;

  bool _move(KitchenTask t, TaskStatus to) {
    if (!_allowed[t.status]!.contains(to)) return false;
    t.status = to;
    return true;
  }

  /// Starts a task unless the station is busy.
  bool start(KitchenTask task) {
    if (at(task.stationKey) != null) return false;
    _tasks.add(task);
    return true;
  }

  /// Adds hand work to the current step. Returns true when a step was finished.
  bool addWork(KitchenTask t, double amount, int now) {
    if (t.status != TaskStatus.inProgress || t.step.type.isTimed || amount <= 0) return false;
    t.stepWork += amount;
    if (t.stepWork + 1e-9 < t.step.work) return false;
    _finishStep(t, now);
    return true;
  }

  void _finishStep(KitchenTask t, int at) {
    if (t.stepIndex >= t.steps.length - 1) {
      if (_move(t, TaskStatus.ready)) t.completionTimestamp = at;
      return;
    }
    t.stepIndex++;
    t.stepWork = 0;
    t.stepStartedAt = at;
    t.addedItems.clear();
  }

  /// Promotes every due task, in the order they came due. Safe for any time step.
  List<KitchenTask> tick(int now) {
    final ready = <KitchenTask>[];
    while (true) {
      KitchenTask? next;
      for (final t in _tasks) {
        if (t.isRunningTimer && t.stepDueAt <= now && (next == null || t.stepDueAt < next.stepDueAt)) next = t;
      }
      if (next == null) return ready;
      _finishStep(next, next.stepDueAt);
      if (next.status == TaskStatus.ready) ready.add(next);
    }
  }

  bool pause(KitchenTask t, int now) {
    if (!_move(t, TaskStatus.paused)) return false;
    t.pausedAt = now;
    return true;
  }

  bool resume(KitchenTask t, int now) {
    if (!_move(t, TaskStatus.inProgress)) return false;
    t.stepStartedAt += now - (t.pausedAt ?? now);
    t.pausedAt = null;
    return true;
  }

  bool cancel(KitchenTask t) {
    if (!_move(t, TaskStatus.cancelled)) return false;
    _tasks.remove(t);
    return true;
  }

  /// Ready to Completed. Succeeds exactly once per task.
  bool complete(KitchenTask t) {
    if (!_move(t, TaskStatus.completed)) return false;
    _tasks.remove(t);
    return true;
  }

  /// Ends a running timer now, for a pizza taken out before the bell.
  void finishNow(KitchenTask t, int now) {
    if (t.status != TaskStatus.inProgress) return;
    t.stepIndex = t.steps.length - 1;
    _finishStep(t, now);
  }

  /// Applies time spent away from the game, but never beyond "just ready".
  void skipAhead(int awayMs, int now) {
    if (awayMs <= 0) return;
    for (final t in _tasks.where((t) => t.isRunningTimer)) {
      final left = t.stepDueAt - now;
      if (left > 0) t.stepStartedAt -= awayMs < left ? awayMs : left;
    }
  }
}
