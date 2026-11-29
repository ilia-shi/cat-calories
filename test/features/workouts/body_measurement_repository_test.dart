import 'package:cat_calories/database/migrations/v001_initial_schema.dart';
import 'package:cat_calories/features/workouts/data/sqlite/workout_record_repository.dart';
import 'package:cat_calories_core/features/workouts/domain/body_measurement.dart';
import 'package:cat_calories_core/features/workouts/domain/exercise.dart';
import 'package:cat_calories_core/features/workouts/domain/muscle_group.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../calorie_tracking/day_key_test_client.dart';

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  late Database db;
  late BodyMeasurementRepository measurements;
  late ExerciseRepository exercises;

  BodyMeasurement waist(double value, DateTime now) => BodyMeasurement.create(
        profileId: 'p1',
        kind: BodyMeasurementKind.waist,
        side: null,
        day: DateTime(2026, 11, 29),
        value: value,
        now: now,
      );

  setUp(() async {
    db = await databaseFactory.openDatabase(inMemoryDatabasePath);
    await db.execute('PRAGMA foreign_keys = OFF');
    await V001InitialSchema().up(db);
    measurements = BodyMeasurementRepository(TestDatabaseClient(db));
    exercises = ExerciseRepository(TestDatabaseClient(db));
  });

  tearDown(() async => db.close());

  test('measuring twice a day leaves one value, the later one', () async {
    await measurements.save(waist(91.0, DateTime(2026, 11, 29, 8)));
    await measurements.save(waist(90.5, DateTime(2026, 11, 29, 21)));

    final rows = await measurements.fetchByProfile('p1');

    expect(rows.single.value, 90.5);
    expect(rows.single.createdAt, DateTime(2026, 11, 29, 8));
  });

  test('a cleared value can be entered again', () async {
    await measurements.save(waist(91.0, DateTime(2026, 11, 29, 8)));
    await measurements.delete(waist(91.0, DateTime(2026, 11, 29, 8)));
    expect(await measurements.fetchByProfile('p1'), isEmpty);

    await measurements.save(waist(90.0, DateTime(2030)));

    expect((await measurements.fetchByProfile('p1')).single.value, 90.0);
    expect(await measurements.findAll(), hasLength(1));
  });

  test('exercise muscles round trip through muscles_json', () async {
    final exercise =
        Exercise.create(profileId: 'p1', name: 'Curl', now: DateTime(2026))
            .withMuscles([
      ExerciseMuscle.of(MuscleGroup.biceps, MuscleRole.primary),
      const ExerciseMuscle('serratus', MuscleRole.secondary),
    ], DateTime(2026));
    await exercises.save(exercise);

    final back = (await exercises.find(exercise.id))!;

    expect(back.toJson()['muscles'], exercise.toJson()['muscles']);
  });
}
