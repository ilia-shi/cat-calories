import 'dart:convert';
import 'dart:io';

import 'package:cat_calories/database/migrations/v001_initial_schema.dart';
import 'package:cat_calories/features/data_transfer/ui/data_transfer_cubit.dart';
import 'package:cat_calories/features/data_transfer/ui/transfer_files.dart';
import 'package:cat_calories/features/metrics/data/sqlite/day_metric_repository.dart';
import 'package:cat_calories/features/sync/syncer.dart';
import 'package:cat_calories/features/workouts/data/sqlite/workout_record_repository.dart';
import 'package:cat_calories/features/workouts/data/workout_record_sync_repository.dart';
import 'package:cat_calories_core/features/data_transfer/domain/transfer_scope.dart';
import 'package:cat_calories_core/features/metrics/domain/day_metric.dart';
import 'package:cat_calories_core/features/metrics/domain/day_metric_entry.dart';
import 'package:cat_calories_core/features/oauth/domain/auth_credentials_repository.dart';
import 'package:cat_calories_core/features/profile/domain/profile.dart';
import 'package:cat_calories_core/features/profile/domain/profile_repository_interface.dart';
import 'package:cat_calories_core/features/sync/domain/scoped_server_link_repository.dart';
import 'package:cat_calories_core/features/sync/domain/sync_server_repository.dart';
import 'package:cat_calories_core/features/sync/sync_adapter.dart';
import 'package:cat_calories_core/features/workouts/domain/body_measurement.dart';
import 'package:cat_calories_core/features/workouts/domain/equipment.dart';
import 'package:cat_calories_core/features/workouts/domain/exercise.dart';
import 'package:cat_calories_core/features/workouts/domain/exercise_entry.dart';
import 'package:cat_calories_core/features/workouts/domain/exercise_set.dart';
import 'package:cat_calories_core/features/workouts/domain/workout_place.dart';
import 'package:cat_calories_core/features/workouts/sync/workout_sync_adapters.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../calorie_tracking/day_key_test_client.dart';

/// Keeps the last shared text and hands it back on pick.
final class MemoryFiles implements TransferFiles {
  String? text;

  MemoryFiles([this.text]);

  @override
  Future<String> share(String fileName, String text) async {
    this.text = text;
    return '/documents/$fileName';
  }

  @override
  Future<String?> pick() async => text;
}

class _UnusedServers implements SyncServerRepositoryInterface {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _UnusedCredentials implements AuthCredentialsRepositoryInterface {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _UnusedLinks implements ScopedServerLinkRepositoryInterface {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Profiles implements ProfileRepositoryInterface {
  @override
  Future<List<Profile>> fetchAll() async => [
        Profile(
          id: 'p1',
          name: 'p1',
          wakingTimeSeconds: 16 * 60 * 60,
          caloriesLimitGoal: 2000,
          createdAt: DateTime(2020),
          updatedAt: DateTime(2020),
        ),
      ];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final class _Store {
  final Database db;
  final WorkoutPlaceRepository places;
  final EquipmentRepository equipment;
  final ExerciseRepository exercises;
  final ExerciseEntryRepository entries;
  final DayMetricRepository dayMetrics;
  final BodyMeasurementRepository measurements;

  _Store(this.db)
      : places = WorkoutPlaceRepository(TestDatabaseClient(db)),
        equipment = EquipmentRepository(TestDatabaseClient(db)),
        exercises = ExerciseRepository(TestDatabaseClient(db)),
        entries = ExerciseEntryRepository(TestDatabaseClient(db)),
        dayMetrics = DayMetricRepository(TestDatabaseClient(db)),
        measurements = BodyMeasurementRepository(TestDatabaseClient(db));

  static Future<_Store> open() async {
    final db = await databaseFactory.openDatabase(inMemoryDatabasePath,
        options: OpenDatabaseOptions(singleInstance: false));
    await db.execute('PRAGMA foreign_keys = OFF');
    await V001InitialSchema().up(db);

    return _Store(db);
  }

  DataTransferCubit cubit(String profileId, MemoryFiles files) =>
      DataTransferCubit(
        DataTransferRepositories(
          places: places,
          equipment: equipment,
          exercises: exercises,
          entries: entries,
          dayMetrics: dayMetrics,
          bodyMeasurements: measurements,
        ),
        files,
        profileId,
        now: () => DateTime(2026, 11, 29, 20),
      );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  final created = DateTime(2026, 11, 1, 10);

  Future<void> fillDiary(_Store store) async {
    await store.places.save(WorkoutPlace(
        id: 'gym',
        profileId: 'p1',
        name: 'Gym',
        createdAt: created,
        updatedAt: created));
    await store.exercises.save(Exercise(
        id: 'squat',
        profileId: 'p1',
        name: 'Squat',
        createdAt: created,
        updatedAt: created));
    await store.equipment.save(Equipment(
        id: 'rack',
        profileId: 'p1',
        placeId: 'gym',
        name: 'Rack',
        createdAt: created,
        updatedAt: created));
    await store.entries.save(ExerciseEntry(
        id: 'e1',
        profileId: 'p1',
        exerciseId: 'squat',
        placeId: 'gym',
        equipmentId: 'rack',
        performedAt: DateTime(2026, 11, 20, 18),
        sets: const [
          ExerciseSet(reps: 5, weight: 100, weightUnit: WeightUnit.kg),
          ExerciseSet(),
        ],
        createdAt: created,
        updatedAt: created));
    await store.dayMetrics.save(DayMetricEntry.manual(
        profileId: 'p1',
        metric: DayMetric.steps,
        day: DateTime(2026, 11, 20),
        value: 9000,
        note: null,
        now: created));
    await store.measurements.save(BodyMeasurement.create(
        profileId: 'p1',
        kind: BodyMeasurementKind.waist,
        side: null,
        day: DateTime(2026, 11, 20),
        value: 91.5,
        now: created));
  }

  Future<void> importAll(DataTransferCubit cubit, TransferScope scope) async {
    final preview = await cubit.prepareImport(scope);
    expect(preview!.errors, isEmpty);
    await cubit.confirm(preview);
  }

  test('an export imports into another phone and a second time adds nothing',
      () async {
    final phone = await _Store.open();
    final tablet = await _Store.open();
    addTearDown(phone.db.close);
    addTearDown(tablet.db.close);
    await fillDiary(phone);
    final files = MemoryFiles();
    final exporter = phone.cubit('p1', files);
    final importer = tablet.cubit('p1', files);

    await exporter.export(TransferScope.workouts);
    await importAll(importer, TransferScope.workouts);
    await exporter.export(TransferScope.metrics);
    await importAll(importer, TransferScope.metrics);

    final entry = (await tablet.entries.fetchByProfile('p1')).single;
    expect(entry.toJson(), (await phone.entries.find('e1'))!.toJson());
    expect((await tablet.equipment.find('rack'))!.placeId, 'gym');
    expect((await tablet.dayMetrics.findAll()).single.value, 9000);
    expect((await tablet.measurements.findAll()).single.value, 91.5);

    await exporter.export(TransferScope.workouts);
    final again = await importer.prepareImport(TransferScope.workouts);
    expect(again!.writesNothing, isTrue);
    expect(again.groups.last.unchanged, 1);
  });

  test('a file of profile p1 lands in p2 beside p1 on the same phone',
      () async {
    final phone = await _Store.open();
    addTearDown(phone.db.close);
    await fillDiary(phone);
    final files = MemoryFiles();

    await phone.cubit('p1', files).export(TransferScope.workouts);
    final second = phone.cubit('p2', files);
    await importAll(second, TransferScope.workouts);
    await phone.cubit('p1', files).export(TransferScope.metrics);
    await importAll(second, TransferScope.metrics);

    final p2 = (await phone.entries.fetchByProfile('p2')).single;
    final p1 = (await phone.entries.fetchByProfile('p1')).single;
    expect(p2.id, isNot('e1'));
    expect(p2.sets.length, 2);
    expect(p1.id, 'e1');
    expect((await phone.exercises.find(p2.exerciseId))!.profileId, 'p2');
    expect((await phone.dayMetrics.findAll()).map((m) => m.profileId),
        unorderedEquals(['p1', 'p2']));

    await phone.cubit('p1', files).export(TransferScope.workouts);
    final again = await second.prepareImport(TransferScope.workouts);
    expect(again!.writesNothing, isTrue);
  });

  test('a broken file writes nothing', () async {
    final phone = await _Store.open();
    addTearDown(phone.db.close);
    final files = MemoryFiles(jsonEncode({
      'format': 'cat_calories.workouts',
      'version': 1,
      'exercises': [
        {'id': 'squat', 'name': 'Squat'},
      ],
      'entries': [
        {'id': 'e1', 'exercise_id': 'squat', 'performed_at': 1},
        {'id': 'e2', 'exercise_id': 'bench', 'performed_at': 1},
      ],
    }));

    final preview =
        await phone.cubit('p1', files).prepareImport(TransferScope.workouts);

    expect(preview!.errors.single.location, 'entries[1] (id e2)');
    expect(await phone.exercises.findAll(), isEmpty);
    expect(await phone.entries.findAll(), isEmpty);
  });

  test('folder sync pushes imported entries with an old updated_at', () async {
    final temp = Directory.systemTemp.createTempSync('data_transfer');
    addTearDown(() => temp.deleteSync(recursive: true));
    final phone = await _Store.open();
    addTearDown(phone.db.close);
    final files = MemoryFiles(jsonEncode({
      'format': 'cat_calories.workouts',
      'version': 1,
      'exercises': [
        {'id': 'bench', 'name': 'Bench', 'updated_at': '2026-03-14T18:00'},
      ],
      'entries': [
        {
          'id': 'e-2026-03-14-1',
          'exercise_id': 'bench',
          'performed_at': '2026-03-14T18:30',
          'updated_at': '2026-03-14T19:00',
          'sets': [
            {'reps': 10},
          ],
        },
      ],
    }));
    await importAll(phone.cubit('p1', files), TransferScope.workouts);

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
            const MethodChannel('plugins.flutter.io/path_provider'),
            (_) async => temp.path);
    final syncer = Syncer(
      serverRepo: _UnusedServers(),
      credentialsRepo: _UnusedCredentials(),
      linkRepo: _UnusedLinks(),
      profileRepo: _Profiles(),
      registry: SyncAdapterRegistry()
        ..register(
            exerciseSyncAdapter(), WorkoutRecordSyncRepository(phone.exercises))
        ..register(exerciseEntrySyncAdapter(),
            WorkoutRecordSyncRepository(phone.entries)),
    );
    final folder = Directory('${temp.path}/folder')..createSync();

    final result = await syncer.syncFolder(folder.path);

    expect(result.error, isNull);
    final logs = folder
        .listSync(recursive: true)
        .whereType<File>()
        .map((file) => file.path.split('/').last);
    expect(logs, containsAll(['exercise.ndjson', 'exercise_entry.ndjson']));
  });
}
