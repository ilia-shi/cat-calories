import 'dart:async';

import 'package:cat_calories_core/features/scale/domain/scale_connection.dart';
import 'package:cat_calories_core/features/scale/domain/stable_weight_detector.dart';
import 'package:test/test.dart';

class _FakeConnection implements ScaleConnectionInterface {
  final _readings = StreamController<ScaleReading>.broadcast();

  @override
  ScaleReading? lastReading;

  void emit(ScaleReading reading) {
    lastReading = reading;
    _readings.add(reading);
  }

  @override
  Stream<ScaleReading> get readings => _readings.stream;

  @override
  ScaleStatus get status => ScaleStatus.connected;

  @override
  Stream<ScaleStatus> get statusChanges => const Stream.empty();

  @override
  Future<TareOutcome> tare({bool requireStable = false}) async =>
      TareOutcome.done;
}

void main() {
  final t0 = DateTime(2026, 12, 13, 15, 42);
  DateTime at(int ms) => t0.add(Duration(milliseconds: ms));

  group('StableWeightDetector', () {
    test('a new weight is settling at first', () {
      final detector = StableWeightDetector();
      expect(detector.add(39.4, at(0)).isStable, isFalse);
      expect(detector.add(39.4, at(500)).isStable, isFalse);
    });

    test('a weight held for the window is stable', () {
      final detector = StableWeightDetector();
      detector.add(39.4, at(0));
      detector.add(39.5, at(400));
      expect(detector.add(39.3, at(1000)).isStable, isTrue);
    });

    test('a change after stability starts settling again', () {
      final detector = StableWeightDetector();
      detector.add(39.4, at(0));
      expect(detector.add(39.4, at(1000)).isStable, isTrue);
      expect(detector.add(52.0, at(1100)).isStable, isFalse);
      expect(detector.add(52.1, at(1600)).isStable, isFalse);
      expect(detector.add(52.0, at(2100)).isStable, isTrue);
    });

    test('pouring keeps it settling', () {
      final detector = StableWeightDetector();
      for (var i = 0; i < 20; i++) {
        expect(detector.add(-i * 1.0, at(i * 200)).isStable, isFalse);
      }
    });

    test('reset forgets the anchor', () {
      final detector = StableWeightDetector();
      detector.add(10, at(0));
      detector.reset();
      expect(detector.add(10, at(1500)).isStable, isFalse);
    });
  });

  group('waitForStableReading', () {
    test('returns the last reading when already stable', () async {
      final connection = _FakeConnection()
        ..lastReading = const ScaleReading(grams: 5, isStable: true);
      expect(await waitForStableReading(connection),
          const ScaleReading(grams: 5, isStable: true));
    });

    test('waits for the next stable reading', () async {
      final connection = _FakeConnection();
      final future = waitForStableReading(connection);
      connection.emit(const ScaleReading(grams: 5, isStable: false));
      connection.emit(const ScaleReading(grams: 6, isStable: true));
      expect(await future, const ScaleReading(grams: 6, isStable: true));
    });

    test('gives up after the timeout', () async {
      final connection = _FakeConnection();
      final result = await waitForStableReading(
        connection,
        timeout: const Duration(milliseconds: 20),
      );
      expect(result, isNull);
    });
  });
}
