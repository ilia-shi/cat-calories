import 'dart:io';

import 'package:cat_calories/database/migrations/v001_initial_schema.dart';
import 'package:cat_calories/features/workouts/data/sqlite/workout_record_repository.dart';
import 'package:cat_calories/features/workouts/data/workout_record_sync_repository.dart';
import 'package:cat_calories/features/sync/syncer.dart';
import 'package:cat_calories_core/features/oauth/domain/auth_credentials_repository.dart';
import 'package:cat_calories_core/features/profile/domain/profile.dart';
import 'package:cat_calories_core/features/profile/domain/profile_repository_interface.dart';
import 'package:cat_calories_core/features/sync/domain/scoped_server_link_repository.dart';
import 'package:cat_calories_core/features/sync/domain/sync_server_repository.dart';
import 'package:cat_calories_core/features/sync/sync_adapter.dart';
import 'package:cat_calories_core/features/workouts/domain/body_measurement.dart';
import 'package:cat_calories_core/features/workouts/domain/exercise.dart';
import 'package:cat_calories_core/features/workouts/domain/exercise_entry.dart';
import 'package:cat_calories_core/features/workouts/domain/exercise_set.dart';
import 'package:cat_calories_core/features/workouts/domain/muscle_group.dart';
import 'package:cat_calories_core/features/workouts/sync/workout_sync_adapters.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../calorie_tracking/day_key_test_client.dart';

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
  final List<Profile> profiles;

  _Profiles(this.profiles);

  @override
  Future<List<Profile>> fetchAll() async => profiles;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Profile _profile(String id) => Profile(
      id: id,
      name: id,
      wakingTimeSeconds: 16 * 60 * 60,
      caloriesLimitGoal: 2000,
      createdAt: DateTime(2020),
      updatedAt: DateTime(2020),
    );

class _Phone {
  final Directory support;
  final Database db;
  final ExerciseEntryRepository entries;
  final ExerciseRepository exercises;
  final BodyMeasurementRepository measurements;
  final Syncer syncer;

  _Phone._(this.support, this.db, this.entries, this.exercises,
      this.measurements, this.syncer);

  static Future<_Phone> create(
      Directory base, String name, String profile) async {
    final support = Directory('${base.path}/$name')..createSync();
    final db = await databaseFactory.openDatabase(inMemoryDatabasePath,
        options: OpenDatabaseOptions(singleInstance: false));
    await db.execute('PRAGMA foreign_keys = OFF');
    await V001InitialSchema().up(db);
    final entries = ExerciseEntryRepository(TestDatabaseClient(db));
    final exercises = ExerciseRepository(TestDatabaseClient(db));
    final measurements = BodyMeasurementRepository(TestDatabaseClient(db));
    final registry = SyncAdapterRegistry()
      ..register(exerciseSyncAdapter(), WorkoutRecordSyncRepository(exercises))
      ..register(
          exerciseEntrySyncAdapter(), WorkoutRecordSyncRepository(entries))
      ..register(bodyMeasurementSyncAdapter(),
          WorkoutRecordSyncRepository(measurements));

    return _Phone._(
      support,
      db,
      entries,
      exercises,
      measurements,
      Syncer(
        serverRepo: _UnusedServers(),
        credentialsRepo: _UnusedCredentials(),
        linkRepo: _UnusedLinks(),
        profileRepo: _Profiles([_profile(profile)]),
        registry: registry,
      ),
    );
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  const pathProvider = MethodChannel('plugins.flutter.io/path_provider');
  late Directory temp;
  late String folder;

  Future<void> sync(_Phone phone) async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
            pathProvider, (_) async => phone.support.path);

    final result = await phone.syncer.syncFolder(folder);

    expect(result.error, isNull);
  }

  ExerciseEntry entry(DateTime now, {String profile = 'p1', int sets = 3}) =>
      ExerciseEntry(
        id: 'e1',
        profileId: profile,
        exerciseId: 'x1',
        performedAt: DateTime(2026, 11, 28, 16),
        sets: [
          for (var i = 0; i < sets; i++)
            ExerciseSet(reps: 10 + i, weight: 25, weightUnit: WeightUnit.kg),
        ],
        createdAt: DateTime(2026, 11, 28, 16),
        updatedAt: now,
      );

  setUp(() {
    temp = Directory.systemTemp.createTempSync('workout_sync');
    folder = (Directory('${temp.path}/folder')..createSync()).path;
  });

  tearDown(() => temp.deleteSync(recursive: true));

  test('an entry arrives with all its sets, and its exercise', () async {
    final phone = await _Phone.create(temp, 'phone', 'p1');
    final tablet = await _Phone.create(temp, 'tablet', 'p1');
    addTearDown(phone.db.close);
    addTearDown(tablet.db.close);

    await phone.exercises.save(Exercise.create(
        profileId: 'p1', name: 'Face Pull', now: DateTime(2026)));
    await phone.entries.save(entry(DateTime(2026, 11, 28, 17)));
    await sync(phone);
    await sync(tablet);

    final rows = await tablet.entries.fetchByProfile('p1');
    expect(rows.single.sets.map((set) => set.reps), [10, 11, 12]);
    expect(
        (await tablet.exercises.fetchByProfile('p1')).single.name, 'Face Pull');
  });

  test('the later edit wins on both phones', () async {
    final phone = await _Phone.create(temp, 'phone', 'p1');
    final tablet = await _Phone.create(temp, 'tablet', 'p1');
    addTearDown(phone.db.close);
    addTearDown(tablet.db.close);

    await phone.entries.save(entry(DateTime(2026, 11, 28, 17), sets: 2));
    await tablet.entries.save(entry(DateTime(2026, 11, 28, 18), sets: 4));

    await sync(phone);
    await sync(tablet);
    await sync(phone);

    for (final device in [phone, tablet]) {
      final rows = await device.entries.fetchByProfile('p1');
      expect(rows.single.sets, hasLength(4));
    }
  });

  test('a deleted entry disappears on the other phone', () async {
    final phone = await _Phone.create(temp, 'phone', 'p1');
    final tablet = await _Phone.create(temp, 'tablet', 'p1');
    addTearDown(phone.db.close);
    addTearDown(tablet.db.close);

    final saved = entry(DateTime(2026, 11, 28, 17));
    await phone.entries.save(saved);
    await sync(phone);
    await sync(tablet);
    expect(await tablet.entries.fetchByProfile('p1'), hasLength(1));

    await phone.entries.delete(saved);
    await sync(phone);
    await sync(tablet);

    expect(await tablet.entries.fetchByProfile('p1'), isEmpty);
  });

  test('an entry of a profile the phone does not have is not written',
      () async {
    final phone = await _Phone.create(temp, 'phone', 'p1');
    final tablet = await _Phone.create(temp, 'tablet', 'p2');
    addTearDown(phone.db.close);
    addTearDown(tablet.db.close);

    await phone.entries.save(entry(DateTime(2026, 11, 28, 17)));
    await sync(phone);
    await sync(tablet);

    expect(await tablet.entries.findAll(), isEmpty);
  });

  test('two phones measuring one day keep the later value', () async {
    final phone = await _Phone.create(temp, 'phone', 'p1');
    final tablet = await _Phone.create(temp, 'tablet', 'p1');
    addTearDown(phone.db.close);
    addTearDown(tablet.db.close);

    BodyMeasurement waist(double value, DateTime now) => BodyMeasurement.create(
          profileId: 'p1',
          kind: BodyMeasurementKind.waist,
          side: null,
          day: DateTime(2026, 11, 29),
          value: value,
          now: now,
        );
    await phone.measurements.save(waist(91, DateTime(2026, 11, 29, 8)));
    await tablet.measurements.save(waist(90.5, DateTime(2026, 11, 29, 9)));

    await sync(phone);
    await sync(tablet);
    await sync(phone);

    for (final device in [phone, tablet]) {
      final rows = await device.measurements.fetchByProfile('p1');
      expect(rows.single.value, 90.5);
    }
  });

  test('exercise muscles reach the other phone', () async {
    final phone = await _Phone.create(temp, 'phone', 'p1');
    final tablet = await _Phone.create(temp, 'tablet', 'p1');
    addTearDown(phone.db.close);
    addTearDown(tablet.db.close);

    await phone.exercises.save(
        Exercise.create(profileId: 'p1', name: 'Curl', now: DateTime(2026))
            .withMuscles([
      ExerciseMuscle.of(MuscleGroup.biceps, MuscleRole.primary),
    ], DateTime(2026)));
    await sync(phone);
    await sync(tablet);

    final pulled = (await tablet.exercises.fetchByProfile('p1')).single;
    expect(pulled.roleOf(MuscleGroup.biceps), MuscleRole.primary);
  });
}
