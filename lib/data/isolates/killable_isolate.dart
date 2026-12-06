import 'dart:async';
import 'dart:isolate';

import 'package:rating_core/rating_core.dart';

import '../../application/ports/app_failure.dart';

/// Why [runInKillableIsolate] produced no result.
enum IsolateRunFailureCode {
  /// The worker did not answer in time and was killed (`detailCode`
  /// `killed` once its exit was confirmed, else `kill_unconfirmed`).
  timeout,

  /// The worker threw or exited without an answer.
  crashed,

  /// The worker isolate could not be started.
  spawnFailed,
}

/// Typed failure of [runInKillableIsolate].
final class IsolateRunFailure extends AppFailure {
  /// Creates an [IsolateRunFailure].
  const IsolateRunFailure({required this.code, super.detailCode, super.cause});

  /// Machine-readable category.
  final IsolateRunFailureCode code;

  @override
  String toString() =>
      'IsolateRunFailure(code: ${code.name}, detailCode: $detailCode)';
}

/// Runs [computation] in a new isolate and returns its result, or a typed
/// failure. Unlike `Isolate.run(...).timeout(...)`, a worker that misses
/// [timeout] is killed (`Isolate.immediate`), so a hostile input cannot keep
/// burning CPU in the background; the call then waits up to [exitGrace] for
/// the exit confirmation. [computation] must be sendable (a top-level or
/// static function, or a closure over sendable values), and so must its
/// result.
Future<Result<T, IsolateRunFailure>> runInKillableIsolate<T>(
  T Function() computation, {
  required Duration timeout,
  Duration exitGrace = const Duration(seconds: 2),
}) async {
  // One port for the answer and the exit notice (null): messages to one
  // port arrive in order, so the answer is always seen before the exit.
  final port = ReceivePort();
  final exited = Completer<void>();

  final Isolate isolate;
  try {
    isolate = await Isolate.spawn<(T Function(), SendPort)>(
      _workerEntry<T>,
      (computation, port.sendPort),
      onExit: port.sendPort,
      // Uncaught async errors end the worker; the exit then reports a crash.
      errorsAreFatal: true,
    );
  } on IsolateSpawnException catch (e) {
    port.close();
    return Err(
      IsolateRunFailure(code: IsolateRunFailureCode.spawnFailed, cause: e),
    );
  } on ArgumentError catch (e) {
    // The computation captured something that cannot be sent.
    port.close();
    return Err(
      IsolateRunFailure(
        code: IsolateRunFailureCode.spawnFailed,
        detailCode: 'not_sendable',
        cause: e,
      ),
    );
  }

  final answer = Completer<Result<T, IsolateRunFailure>>();
  var killedOnTimeout = false;
  port.listen((message) {
    if (message == null) {
      if (!exited.isCompleted) exited.complete();
      return;
    }
    if (answer.isCompleted) return;
    answer.complete(switch (message) {
      _Value<T>(:final value) => Ok(value),
      _Thrown(:final type) => Err(
        IsolateRunFailure(
          code: IsolateRunFailureCode.crashed,
          detailCode: type,
        ),
      ),
      _ => const Err(
        IsolateRunFailure(
          code: IsolateRunFailureCode.crashed,
          detailCode: 'unexpected_message',
        ),
      ),
    });
  });
  // An exit without an answer (killed from elsewhere, fatal error).
  unawaited(
    exited.future.then((_) {
      // After a timeout kill the timer reports the outcome, not this.
      if (!answer.isCompleted && !killedOnTimeout) {
        answer.complete(
          const Err(
            IsolateRunFailure(
              code: IsolateRunFailureCode.crashed,
              detailCode: 'exited_without_result',
            ),
          ),
        );
      }
    }),
  );

  final timer = Timer(timeout, () async {
    if (answer.isCompleted) return;
    killedOnTimeout = true;
    isolate.kill(priority: Isolate.immediate);
    final confirmed = await exited.future
        .then((_) => true)
        .timeout(exitGrace, onTimeout: () => false);
    if (!answer.isCompleted) {
      answer.complete(
        Err(
          IsolateRunFailure(
            code: IsolateRunFailureCode.timeout,
            detailCode: confirmed ? 'killed' : 'kill_unconfirmed',
          ),
        ),
      );
    }
  });

  final result = await answer.future;
  timer.cancel();
  port.close();
  return result;
}

/// Messages from the worker. The error is sent as its type name only:
/// exception text may contain file content or paths.
final class _Value<T> {
  const _Value(this.value);
  final T value;
}

final class _Thrown {
  const _Thrown(this.type);
  final String type;
}

void _workerEntry<T>((T Function(), SendPort) message) {
  final (computation, reply) = message;
  Object answer;
  try {
    answer = _Value<T>(computation());
  } on Object catch (e) {
    // Fail closed: any throwable becomes a typed crash for the caller.
    answer = _Thrown(e.runtimeType.toString());
  }
  Isolate.exit(reply, answer);
}
