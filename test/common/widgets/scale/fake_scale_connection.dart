import 'dart:async';

import 'package:cat_calories_core/features/scale/domain/scale_connection.dart';

class FakeScaleConnection implements ScaleConnectionInterface {
  final _status = StreamController<ScaleStatus>.broadcast(sync: true);
  final _readings = StreamController<ScaleReading>.broadcast(sync: true);

  ScaleStatus _current;
  ScaleReading? _last;
  final List<bool> tareCalls = [];
  TareOutcome tareOutcome = TareOutcome.done;

  FakeScaleConnection({ScaleStatus status = ScaleStatus.connected})
      : _current = status;

  void emit(double grams, {bool stable = true}) {
    final reading = ScaleReading(grams: grams, isStable: stable);
    _last = reading;
    _readings.add(reading);
  }

  void setStatus(ScaleStatus status) {
    _current = status;
    _status.add(status);
  }

  @override
  ScaleStatus get status => _current;

  @override
  Stream<ScaleStatus> get statusChanges => _status.stream;

  @override
  ScaleReading? get lastReading => _last;

  @override
  Stream<ScaleReading> get readings => _readings.stream;

  @override
  Future<TareOutcome> tare({bool requireStable = false}) async {
    tareCalls.add(requireStable);
    return tareOutcome;
  }
}
