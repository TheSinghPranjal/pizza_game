/// Outcome of a player command. A refusal carries a friendly reason.
class ActionResult {
  const ActionResult._(this.ok, this.message);
  const ActionResult.done([String? message]) : this._(true, message);
  const ActionResult.refused(String message) : this._(false, message);

  final bool ok;
  final String? message;

  @override
  String toString() => ok ? 'done' : 'refused: $message';
}
