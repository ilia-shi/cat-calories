import 'dart:async';
import 'dart:typed_data';

import 'package:universal_ble/universal_ble.dart';

final class ScaleCandidate {
  final String deviceId;
  final String name;

  const ScaleCandidate({required this.deviceId, required this.name});
}

abstract interface class ScaleBleTransport {
  Future<bool> hasPermissions();

  /// Returns false when the user denied a permission.
  Future<bool> requestPermissions();

  Future<bool> isBluetoothOn();

  /// Scans while subscribed.
  Stream<ScaleCandidate> scan();

  /// Connects and discovers services.
  Future<void> connect(String deviceId, {required Duration timeout});
  Future<void> disconnect(String deviceId);
  Stream<bool> connectionChanges(String deviceId);

  Future<void> subscribe(
      String deviceId, String service, String characteristic);
  Stream<List<int>> values(String deviceId, String characteristic);
  Future<void> write(
    String deviceId,
    String service,
    String characteristic,
    List<int> bytes,
  );
}

class UniversalBleScaleTransport implements ScaleBleTransport {
  @override
  Future<bool> hasPermissions() => UniversalBle.hasPermissions();

  @override
  Future<bool> requestPermissions() async {
    try {
      await UniversalBle.requestPermissions();
      return true;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> isBluetoothOn() async =>
      await UniversalBle.getBluetoothAvailabilityState() ==
      AvailabilityState.poweredOn;

  @override
  Stream<ScaleCandidate> scan() {
    late final StreamController<ScaleCandidate> controller;
    StreamSubscription<BleDevice>? sub;
    controller = StreamController<ScaleCandidate>(
      onListen: () {
        sub = UniversalBle.scanStream.listen((device) {
          final name = device.name;
          if (name != null && name.isNotEmpty) {
            controller
                .add(ScaleCandidate(deviceId: device.deviceId, name: name));
          }
        });
        UniversalBle.startScan().catchError(controller.addError);
      },
      onCancel: () async {
        await sub?.cancel();
        await UniversalBle.stopScan();
      },
    );
    return controller.stream;
  }

  @override
  Future<void> connect(String deviceId, {required Duration timeout}) async {
    await UniversalBle.connect(deviceId, timeout: timeout);
    await UniversalBle.discoverServices(deviceId);
  }

  @override
  Future<void> disconnect(String deviceId) => UniversalBle.disconnect(deviceId);

  @override
  Stream<bool> connectionChanges(String deviceId) =>
      UniversalBle.connectionStream(deviceId);

  @override
  Future<void> subscribe(
          String deviceId, String service, String characteristic) =>
      UniversalBle.subscribeNotifications(deviceId, service, characteristic);

  @override
  Stream<List<int>> values(String deviceId, String characteristic) =>
      UniversalBle.characteristicValueStream(deviceId, characteristic);

  @override
  Future<void> write(
    String deviceId,
    String service,
    String characteristic,
    List<int> bytes,
  ) =>
      UniversalBle.write(
        deviceId,
        service,
        characteristic,
        Uint8List.fromList(bytes),
      );
}
