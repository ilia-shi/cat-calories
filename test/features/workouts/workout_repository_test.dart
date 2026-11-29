import 'package:cat_calories/database/migrations/v001_initial_schema.dart';
import 'package:cat_calories/database/migrations/v021_add_workouts.dart';
import 'package:cat_calories/database/migrations/v022_add_muscle_load.dart';
import 'package:cat_calories/features/workouts/data/sqlite/workout_record_repository.dart';
import 'package:cat_calories/features/workouts/data/workout_record_sync_repository.dart';
import 'package:cat_calories_core/features/workouts/domain/exercise.dart';
import 'package:cat_calories_core/features/workouts/domain/exercise_entry.dart';
import 'package:cat_calories_core/features/workouts/domain/exercise_set.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../calorie_tracking/day_key_test_client.dart';

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  late Database db;
  late ExerciseEntryRepository entries;
  late ExerciseRepository exercises;

  ExerciseEntry entry({
    String id = 'e1',
    String profileId = 'p1',
    DateTime? performedAt,
    DateTime? now,
    List<ExerciseSet> sets = const [],
  }) =>
      ExerciseEntry(
        id: id,
        profileId: profileId,
        exerciseId: 'x1',
        performedAt: performedAt ?? DateTime(2026, 11, 28, 16),
        sets: sets,
        createdAt: now ?? DateTime(2026, 11, 28, 16),
        updatedAt: now ?? DateTime(2026, 11, 28, 16),
      );

  setUp(() async {
    db = await databaseFactory.openDatabase(inMemoryDatabasePath);
    await db.execute('PRAGMA foreign_keys = OFF');
    await V001InitialSchema().up(db);
    entries = ExerciseEntryRepository(TestDatabaseClient(db));
    exercises = ExerciseRepository(TestDatabaseClient(db));
  });

  tearDown(() async => db.close());

  test('a fresh install and v021 + v022 build the same tables and indexes',
      () async {
    const tables = [
      'workout_places',
      'exercises',
      'equipment',
      'exercise_entries',
      'body_measurements',
    ];
    Future<List<Object?>> schema(Database database) async {
      final result = <Object?>[];
      for (final table in tables) {
        final columns = await database.rawQuery('PRAGMA table_info($table)');
        final indexes = await database.rawQuery('PRAGMA index_list($table)');
        result
          ..addAll(
              columns.map((row) => (row['name'], row['type'], row['notnull'])))
          ..addAll(indexes.map((row) => row['name']));
      }

      return result;
    }

    final upgraded = await databaseFactory.openDatabase(inMemoryDatabasePath);
    addTearDown(upgraded.close);
    await upgraded.execute('CREATE TABLE IF NOT EXISTS profiles(id TEXT)');
    for (final table in tables) {
      await upgraded.execute('DROP TABLE IF EXISTS $table');
    }
    await V021AddWorkouts().up(upgraded);
    await V022AddMuscleLoad().up(upgraded);

    expect(await schema(upgraded), await schema(db));
  });

  test('saving twice keeps one row and the original created_at', () async {
    await entries.save(entry());
    await entries.save(entry(now: DateTime(2026, 11, 29)));

    final rows = await entries.fetchByProfile('p1');

    expect(rows, hasLength(1));
    expect(rows.single.createdAt, DateTime(2026, 11, 28, 16));
    expect(rows.single.updatedAt, DateTime(2026, 11, 29));
  });

  test('sets round trip through sets_json, unknown keys included', () async {
    final set = ExerciseSet.fromJson({
      'completed_at': DateTime(2026, 11, 28, 16, 22).millisecondsSinceEpoch,
      'side': 'left',
      'reps': 9,
      'weight': 32.5,
      'weight_unit': 'kg',
      'rir_min': 0,
      'rir_max': 0,
      'tempo': '3-1-1',
    });
    await entries.save(entry(sets: [set, const ExerciseSet()]));

    final back = (await entries.find('e1'))!;

    expect(back.sets, hasLength(2));
    expect(back.sets.first.toJson(), set.toJson());
    expect(back.sets.last.isBlank, isTrue);
  });

  test('a deleted entry is hidden from lists and kept for sync', () async {
    await entries.save(entry());
    await entries.delete(entry());

    expect(await entries.fetchByProfile('p1'), isEmpty);
    expect(await entries.fetchByExercise('p1', 'x1'), isEmpty);
    expect(await entries.findLatest('p1'), isNull);
    expect((await entries.findAll()).single.isDeleted, isTrue);
  });

  test('entries of an exercise come newest first', () async {
    await entries.save(entry(id: 'old', performedAt: DateTime(2026, 11, 1)));
    await entries.save(entry(id: 'new', performedAt: DateTime(2026, 11, 20)));

    final rows = await entries.fetchByExercise('p1', 'x1');

    expect(rows.map((row) => row.id), ['new', 'old']);
    expect((await entries.findLatest('p1'))?.id, 'new');
  });

  test('archived exercises stay in the profile list', () async {
    final exercise = Exercise.create(
            profileId: 'p1', name: 'Shoulder press', now: DateTime(2026))
        .edited(
            name: 'Shoulder press',
            techniqueNote: null,
            referenceUrl: null,
            archived: true,
            now: DateTime(2026, 2));
    await exercises.save(exercise);

    expect((await exercises.fetchByProfile('p1')).single.isArchived, isTrue);
  });

  test('the sync repository sends deleted rows of linked profiles only',
      () async {
    await entries.save(entry());
    await entries.delete(entry());
    await entries.save(entry(id: 'e2', profileId: 'p2'));

    final rows =
        await WorkoutRecordSyncRepository(entries).findAllByScopes({'p1'});

    expect(rows.single.isDeleted, isTrue);
  });
}
