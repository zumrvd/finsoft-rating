/// Port providing current UTC timestamps for persistence and audit logs.
abstract interface class Clock {
  /// Returns the current instant in UTC.
  DateTime nowUtc();
}
