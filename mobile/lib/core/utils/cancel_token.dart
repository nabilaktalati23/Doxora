/// Asks a long job to stop. The job looks at it between its steps (a page of a
/// render, a chunk of a file) and stops at the next one, leaving nothing half
/// made.
class CancelToken {
  bool _cancelled = false;

  bool get isCancelled => _cancelled;

  void cancel() => _cancelled = true;
}
