import 'package:cat_calories_core/features/workouts/domain/body_measurement.dart';
import 'package:cat_calories_core/features/workouts/domain/equipment.dart';
import 'package:cat_calories_core/features/workouts/domain/exercise.dart';
import 'package:cat_calories_core/features/workouts/domain/exercise_entry.dart';
import 'package:cat_calories_core/features/workouts/domain/workout_place.dart';
import 'package:cat_calories_core/features/workouts/domain/workout_record.dart';

abstract interface class WorkoutRecordRepositoryInterface<
    T extends WorkoutRecord> {
  /// Includes soft-deleted rows, which sync must keep sending.
  Future<List<T>> findAll();

  /// Excludes soft-deleted rows; archived rows are included.
  Future<List<T>> fetchByProfile(String profileId);

  /// Includes soft-deleted rows.
  Future<T?> find(String id);

  /// Inserts or overwrites by id and keeps the row's original `created_at`.
  Future<void> save(T record);

  /// Marks [record] as deleted and leaves the row for sync to carry.
  Future<void> delete(T record);

  /// Removes the row. Only for applying a deletion pulled from sync.
  Future<void> purge(String id);
}

abstract interface class WorkoutPlaceRepositoryInterface
    implements WorkoutRecordRepositoryInterface<WorkoutPlace> {}

abstract interface class ExerciseRepositoryInterface
    implements WorkoutRecordRepositoryInterface<Exercise> {}

abstract interface class EquipmentRepositoryInterface
    implements WorkoutRecordRepositoryInterface<Equipment> {}

abstract interface class ExerciseEntryRepositoryInterface
    implements WorkoutRecordRepositoryInterface<ExerciseEntry> {
  /// Entries of [exerciseId], newest first, without soft-deleted ones.
  Future<List<ExerciseEntry>> fetchByExercise(
    String profileId,
    String exerciseId,
  );

  /// The latest entry of the profile, used to pre-select a place.
  Future<ExerciseEntry?> findLatest(String profileId);
}

abstract interface class BodyMeasurementRepositoryInterface
    implements WorkoutRecordRepositoryInterface<BodyMeasurement> {}
