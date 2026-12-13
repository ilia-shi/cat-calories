import 'dart:async';

import 'package:cat_calories_core/features/scale/domain/bookoo_protocol.dart';
import 'package:cat_calories_core/features/scale/domain/scale_connection.dart';
import 'package:cat_calories_core/features/scale/domain/stable_weight_detector.dart';

import 'scale_ble_transport.dart';
import 'scale_pairing_store.dart';

/// Holds the connection to the paired BOOKOO Themis Mini while the app is in
/// the foreground: [start] on resume, [stop] on pause.
class BookooScaleConnection implements ScaleConnectionInterface {
  final ScaleBleTransport _transport;
  final ScalePairingStore _store;
  final DateTime Function() _clock;
  final Duration connectTimeout;
  final Duration retryDelay;
  final Duration tareGuard;

  final _statusController = StreamController<ScaleStatus>.broadcast();
  final _readingsController = StreamController<ScaleReading>.broadcast();
  final _detector = StableWeightDetector();

  ScaleStatus _status = ScaleStatus.notPaired;
  ScaleReading? _lastReading;
  PairedScale? _paired;
  bool _started = false;
  int _generation = 0;
  Completer<void>? _stopSignal;
  DateTime? _tareGuardUntil;


  BookooScaleConnection({
    required ScaleBleTransport transport,
    required ScalePairingStore store,
    DateTime Function()? clock,
    this.connectTimeout = const Duration(seconds: 10),
    this.retryDelay = const Duration(seconds: 3),
    this.tareGuard = const Duration(seconds: 3),
  })  : _transport = transport,
        _store = store,
        _clock = clock ?? DateTime.now;

  @override
  ScaleStatus get status => _status;

  @override
  Stream<ScaleStatus> get statusChanges => _statusController.stream;

  @override
  ScaleReading? get lastReading => _lastReading;

  @override
  Stream<ScaleReading> get readings => _readingsController.stream;

  PairedScale? get pairedScale => _paired;

  Future<void> start() async {
    if (_started) {
      return;
    }
    _started = true;
    final generation = ++_generation;
    _paired = await _store.load();
    if (!_isCurrent(generation)) {
      return;
    }
    final paired = _paired;
    if (paired == null) {
      _setStatus(ScaleStatus.notPaired);
      return;
    }
    _setStatus(ScaleStatus.searching);
    unawaited(_connectLoop(paired.deviceId, generation));
  }

  void stop() {
    if (!_started) {
      return;
    }
    _started = false;
    _generation++;
    _completeStopSignal();
    final paired = _paired;
    if (paired != null) {
      unawaited(_transport.disconnect(paired.deviceId).catchError((_) {}));
    }
    _clearReading();
    _setStatus(paired == null ? ScaleStatus.notPaired : ScaleStatus.searching);
  }

  Future<bool> ensurePermissions() async {
    if (await _transport.hasPermissions()) {
      return true;
    }
    return _transport.requestPermissions();
  }

  Future<bool> isBluetoothOn() => _transport.isBluetoothOn();

  Stream<ScaleCandidate> scanForScales() => _transport.scan().where(
      (candidate) => candidate.name.toUpperCase().startsWith(bookooNamePrefix));

  Future<void> pair(ScaleCandidate candidate) async {
    stop();
    await _store.save(
      PairedScale(deviceId: candidate.deviceId, name: candidate.name),
    );
    await start();
  }

  Future<void> forget() async {
    stop();
    await _store.clear();
    _paired = null;
    _setStatus(ScaleStatus.notPaired);
  }

  @override
  Future<TareOutcome> tare({bool requireStable = false}) async {
    final paired = _paired;
    if (paired == null || _status != ScaleStatus.connected) {
      return TareOutcome.notConnected;
    }
    final stable = await waitForStableReading(this);
    if (stable == null && requireStable) {
      return TareOutcome.notSettled;
    }
    if (_status != ScaleStatus.connected) {
      return TareOutcome.notConnected;
    }
    try {
      await _transport.write(
        paired.deviceId,
        bookooServiceUuid,
        bookooCommandCharacteristicUuid,
        bookooTareCommand,
      );
    } catch (_) {
      return TareOutcome.failed;
    }
    _tareGuardUntil = _clock().add(tareGuard);
    _clearReading();
    return TareOutcome.done;
  }

  bool _isCurrent(int generation) => _started && generation == _generation;

  Future<void> _connectLoop(String deviceId, int generation) async {
    while (_isCurrent(generation)) {
      try {
        if (!await _transport.hasPermissions()) {
          // Without permission nothing can connect; the pairing screen asks
          // for it and restarts the connection.
          _setStatus(ScaleStatus.notFound);
          return;
        }
        await _transport.connect(deviceId, timeout: connectTimeout);
        if (!_isCurrent(generation)) {
          unawaited(_transport.disconnect(deviceId).catchError((_) {}));
          return;
        }
        await _watchConnection(deviceId, generation);
      } catch (_) {
        if (_isCurrent(generation)) {
          _setStatus(ScaleStatus.notFound);
        }
      }
      if (!_isCurrent(generation)) {
        return;
      }
      await Future<void>.delayed(retryDelay);
    }
  }

  Future<void> _watchConnection(String deviceId, int generation) async {
    final disconnected = Completer<void>();
    _stopSignal = disconnected;

    final connectionSub =
        _transport.connectionChanges(deviceId).listen((connected) {
      if (!connected && !disconnected.isCompleted) {
        disconnected.complete();
      }
    });
    final valuesSub = _transport
        .values(deviceId, bookooWeightCharacteristicUuid)
        .listen(_onFrame);

    try {
      await _transport.subscribe(
        deviceId,
        bookooServiceUuid,
        bookooWeightCharacteristicUuid,
      );
      if (_isCurrent(generation)) {
        _detector.reset();
        _setStatus(ScaleStatus.connected);
        await disconnected.future;
      }
    } finally {
      await connectionSub.cancel();
      await valuesSub.cancel();
      _clearReading();
      if (_isCurrent(generation)) {
        _setStatus(ScaleStatus.searching);
      }
    }
  }

  void _onFrame(List<int> bytes) {
    final grams = parseBookooFrame(bytes);
    if (grams == null) {
      return;
    }
    final now = _clock();

    final guardUntil = _tareGuardUntil;
    if (guardUntil != null) {
      // Frames sent before the scale applied the tare still carry the old
      // weight; showing them would fill the field with the previous product.
      if (grams.abs() > 1.0 && now.isBefore(guardUntil)) {
        return;
      }
      _tareGuardUntil = null;
      _detector.reset();
    }

    final reading = _detector.add(grams, now);
    _lastReading = reading;
    _readingsController.add(reading);
  }

  void _clearReading() {
    _lastReading = null;
    _detector.reset();
  }

  void _completeStopSignal() {
    final signal = _stopSignal;
    if (signal != null && !signal.isCompleted) {
      signal.complete();
    }
    _stopSignal = null;
  }

  void _setStatus(ScaleStatus status) {
    if (_status == status) {
      return;
    }
    _status = status;
    _statusController.add(status);
  }
}
