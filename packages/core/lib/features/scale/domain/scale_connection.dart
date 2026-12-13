import 'dart:async';

final class ScaleReading {
  /// Signed: negative when food was taken off a tared scale.
  final double grams;
  final bool isStable;

  const ScaleReading({required this.grams, required this.isStable});

  @override
  bool operator ==(Object other) =>
      other is ScaleReading && other.grams == grams && other.isStable == isStable;

  @override
  int get hashCode => Object.hash(grams, isStable);

  @override
  String toString() => 'ScaleReading($grams g, stable: $isStable)';
}

enum ScaleStatus { notPaired, searching, connected, notFound }

enum TareOutcome { done, notConnected, notSettled, failed }

abstract interface class ScaleConnectionInterface {
  ScaleStatus get status;
  Stream<ScaleStatus> get statusChanges;

  ScaleReading? get lastReading;
  Stream<ScaleReading> get readings;

  /// Waits for a stable reading (up to 3 s) before writing the command, and
  /// hides the readings sent before the scale applied it. Without a stable
  /// reading the command is still sent, unless [requireStable] — then the tare
  /// is skipped with [TareOutcome.notSettled].
  Future<TareOutcome> tare({bool requireStable = false});
}

/// Completes with the first stable reading within [timeout], or null.
Future<ScaleReading?> waitForStableReading(
  ScaleConnectionInterface connection, {
  Duration timeout = const Duration(seconds: 3),
}) async {
  final last = connection.lastReading;
  if (last != null && last.isStable) {
    return last;
  }
  try {
    return await connection.readings
        .firstWhere((reading) => reading.isStable)
        .timeout(timeout);
  } on TimeoutException {
    return null;
  } on StateError {
    return null;
  }
}
