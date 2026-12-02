/// Outcome of a fallible operation returning either [Ok] or [Err].
sealed class Result<T, E> {
  /// Base constructor for [Result] variants.
  const Result();

  /// Whether this result holds a success [Ok] value.
  bool get isOk => this is Ok<T, E>;

  /// Whether this result holds a failure [Err] value.
  bool get isErr => this is Err<T, E>;

  /// Exhaustively transforms this [Result] using [ok] or [err].
  R when<R>({
    required R Function(T value) ok,
    required R Function(E error) err,
  }) {
    switch (this) {
      case Ok<T, E>(:final value):
        return ok(value);
      case Err<T, E>(:final error):
        return err(error);
    }
  }
}

/// Successful [Result] variant carrying [value].
final class Ok<T, E> extends Result<T, E> {
  /// Creates an [Ok] result holding [value].
  const Ok(this.value);

  /// The success value.
  final T value;

  @override
  bool operator ==(Object other) =>
      identical(this, other) || (other is Ok<T, E> && value == other.value);

  @override
  int get hashCode => Object.hash(Ok, value);

  @override
  String toString() => 'Ok($value)';
}

/// Failure [Result] variant carrying [error].
final class Err<T, E> extends Result<T, E> {
  /// Creates an [Err] result holding [error].
  const Err(this.error);

  /// The failure value.
  final E error;

  @override
  bool operator ==(Object other) =>
      identical(this, other) || (other is Err<T, E> && error == other.error);

  @override
  int get hashCode => Object.hash(Err, error);

  @override
  String toString() => 'Err($error)';
}
