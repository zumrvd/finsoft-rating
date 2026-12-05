import '../../application/ports/clock.dart';

/// Production [Clock] backed by [DateTime.now().toUtc()].
final class SystemClock implements Clock {
  /// Creates a [SystemClock].
  const SystemClock();

  @override
  DateTime nowUtc() => DateTime.now().toUtc();
}
