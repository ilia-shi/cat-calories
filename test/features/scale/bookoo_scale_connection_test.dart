import 'dart:async';

import 'package:cat_calories/features/scale/data/bookoo_scale_connection.dart';
import 'package:cat_calories/features/scale/data/scale_ble_transport.dart';
import 'package:cat_calories/features/scale/data/scale_pairing_store.dart';
import 'package:cat_calories_core/features/scale/domain/bookoo_protocol.dart';
import 'package:cat_calories_core/features/scale/domain/scale_connection.dart';
import 'package:flutter_test/flutter_test.dart';

List<int> frame(double grams) {
  final raw = (grams.abs() * 100).round();
  final bytes = [
    0x03, 0x0B, 0, 0, 0, 0x01, grams < 0 ? 0x2D : 0x2B, //
    (raw >> 16) & 0xFF, (raw >> 8) & 0xFF, raw & 0xFF,
    0x2B, 0, 0, 0x3C, 0x00, 0x96, 0x01, 0, 0, 0,
  ];
  var checksum = 0;
  for (var i = 0; i < 19; i++) {
    checksum ^= bytes[i];
  }
  bytes[19] = checksum;
  return bytes;
}

class FakeTransport implements ScaleBleTransport {
  bool permissions = true;
  bool deviceInRange = true;
  final connection = StreamController<bool>.broadcast();
  final valueStream = StreamController<List<int>>.broadcast();
  final writes = <List<int>>[];
  int connectAttempts = 0;
  bool connected = false;

  @override
  Future<bool> hasPermissions() async => permissions;

  @override
  Future<bool> requestPermissions() async => permissions;

  @override
  Future<bool> isBluetoothOn() async => true;

  @override
  Stream<ScaleCandidate> scan() => Stream.fromIterable(const [
        ScaleCandidate(deviceId: 'aa', name: 'BOOKOO_SC 740944'),
        ScaleCandidate(deviceId: 'bb', name: 'Headphones'),
      ]);

  @override
  Future<void> connect(String deviceId, {required Duration timeout}) async {
    connectAttempts++;
    if (!deviceInRange) {
      throw Exception('not found');
    }
    connected = true;
  }

  @override
  Future<void> disconnect(String deviceId) async {
    connected = false;
  }

  @override
  Stream<bool> connectionChanges(String deviceId) => connection.stream;

  @override
  Future<void> subscribe(String deviceId, String service, String characteristic) async {}

  @override
  Stream<List<int>> values(String deviceId, String characteristic) => valueStream.stream;

  @override
  Future<void> write(
    String deviceId,
    String service,
    String characteristic,
    List<int> bytes,
  ) async {
    writes.add(bytes);
  }
}

class MemoryStore implements ScalePairingStore {
  PairedScale? scale;

  MemoryStore([this.scale]);

  @override
  Future<PairedScale?> load() async => scale;

  @override
  Future<void> save(PairedScale scale) async => this.scale = scale;

  @override
  Future<void> clear() async => scale = null;
}

void main() {
  late FakeTransport transport;
  late DateTime now;
  const paired = PairedScale(deviceId: 'aa', name: 'BOOKOO_SC 740944');

  BookooScaleConnection create(MemoryStore store) => BookooScaleConnection(
        transport: transport,
        store: store,
        clock: () => now,
        retryDelay: const Duration(milliseconds: 10),
      );

  Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 1));

  Future<void> send(double grams, {int afterMs = 200}) async {
    now = now.add(Duration(milliseconds: afterMs));
    transport.valueStream.add(frame(grams));
    await settle();
  }

  setUp(() {
    transport = FakeTransport();
    now = DateTime(2026, 12, 13, 15, 42);
  });

  test('without a paired scale the status is notPaired', () async {
    final connection = create(MemoryStore());
    await connection.start();
    expect(connection.status, ScaleStatus.notPaired);
    expect(transport.connectAttempts, 0);
  });

  test('connects to the paired scale and streams signed readings', () async {
    final connection = create(MemoryStore(paired));
    final readings = <ScaleReading>[];
    connection.readings.listen(readings.add);

    await connection.start();
    await settle();
    expect(connection.status, ScaleStatus.connected);

    await send(39.4);
    await send(-12.3);
    expect(readings.map((r) => r.grams), [39.4, -12.3]);
    expect(connection.lastReading!.grams, -12.3);
  });

  test('a weight held for a second becomes stable', () async {
    final connection = create(MemoryStore(paired));
    await connection.start();
    await settle();
    for (var i = 0; i < 6; i++) {
      await send(39.4);
    }
    expect(connection.lastReading!.isStable, isTrue);
  });

  test('corrupt frames are ignored', () async {
    final connection = create(MemoryStore(paired));
    await connection.start();
    await settle();
    final bad = frame(50)..[19] ^= 0xFF;
    transport.valueStream.add(bad);
    await settle();
    expect(connection.lastReading, isNull);
  });

  test('a scale out of range reads notFound and keeps retrying', () async {
    transport.deviceInRange = false;
    final connection = create(MemoryStore(paired));
    await connection.start();
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(connection.status, ScaleStatus.notFound);
    expect(transport.connectAttempts, greaterThan(1));

    transport.deviceInRange = true;
    await Future<void>.delayed(const Duration(milliseconds: 30));
    expect(connection.status, ScaleStatus.connected);
    connection.stop();
  });

  test('losing the link clears the reading and reconnects', () async {
    final connection = create(MemoryStore(paired));
    await connection.start();
    await settle();
    await send(10);
    transport.connection.add(false);
    await settle();
    expect(connection.lastReading, isNull);
    await Future<void>.delayed(const Duration(milliseconds: 30));
    expect(connection.status, ScaleStatus.connected);
    connection.stop();
  });

  test('stop disconnects and start reconnects', () async {
    final connection = create(MemoryStore(paired));
    await connection.start();
    await settle();
    connection.stop();
    await settle();
    expect(transport.connected, isFalse);
    expect(connection.status, isNot(ScaleStatus.connected));

    await connection.start();
    await settle();
    expect(connection.status, ScaleStatus.connected);
  });

  group('tare', () {
    test('is refused when not connected', () async {
      final connection = create(MemoryStore());
      await connection.start();
      expect(await connection.tare(), TareOutcome.notConnected);
    });

    test('writes the command once the reading is stable', () async {
      final connection = create(MemoryStore(paired));
      await connection.start();
      await settle();
      for (var i = 0; i < 6; i++) {
        await send(39.4);
      }
      expect(await connection.tare(), TareOutcome.done);
      expect(transport.writes, [bookooTareCommand]);
    });

    test('with requireStable, skips when the reading never settles', () async {
      final connection = BookooScaleConnection(
        transport: transport,
        store: MemoryStore(paired),
        clock: () => now,
      );
      await connection.start();
      await settle();
      await send(10);
      final outcome = await connection.tare(requireStable: true);
      expect(outcome, TareOutcome.notSettled);
      expect(transport.writes, isEmpty);
    });

    test('hides frames with the old weight until zero or the guard ends', () async {
      final connection = create(MemoryStore(paired));
      final readings = <double>[];
      connection.readings.listen((r) => readings.add(r.grams));
      await connection.start();
      await settle();
      for (var i = 0; i < 6; i++) {
        await send(39.4);
      }
      readings.clear();

      await connection.tare();
      await send(39.4, afterMs: 100);
      expect(readings, isEmpty);
      expect(connection.lastReading, isNull);

      await send(0.1, afterMs: 100);
      expect(readings, [0.1]);
    });

    test('the guard expires after 3 seconds', () async {
      final connection = create(MemoryStore(paired));
      final readings = <double>[];
      connection.readings.listen((r) => readings.add(r.grams));
      await connection.start();
      await settle();
      for (var i = 0; i < 6; i++) {
        await send(39.4);
      }
      readings.clear();
      await connection.tare();
      await send(39.4, afterMs: 3100);
      expect(readings, [39.4]);
    });
  });

  group('pairing', () {
    test('scan lists only BOOKOO devices', () async {
      final connection = create(MemoryStore());
      final found = await connection.scanForScales().toList();
      expect(found.map((c) => c.name), ['BOOKOO_SC 740944']);
    });

    test('pair stores the scale and connects', () async {
      final store = MemoryStore();
      final connection = create(store);
      await connection.start();
      await connection.pair(const ScaleCandidate(deviceId: 'aa', name: 'BOOKOO_SC 740944'));
      await settle();
      expect(store.scale!.deviceId, 'aa');
      expect(connection.status, ScaleStatus.connected);
    });

    test('forget disconnects and clears the pairing', () async {
      final store = MemoryStore(paired);
      final connection = create(store);
      await connection.start();
      await settle();
      await connection.forget();
      expect(store.scale, isNull);
      expect(connection.status, ScaleStatus.notPaired);
      expect(transport.connected, isFalse);
    });
  });
}
