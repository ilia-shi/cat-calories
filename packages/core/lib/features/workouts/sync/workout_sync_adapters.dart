import 'package:cat_calories_core/features/sync/sync_adapter.dart';
import 'package:cat_calories_core/features/workouts/domain/body_measurement.dart';
import 'package:cat_calories_core/features/workouts/domain/equipment.dart';
import 'package:cat_calories_core/features/workouts/domain/exercise.dart';
import 'package:cat_calories_core/features/workouts/domain/exercise_entry.dart';
import 'package:cat_calories_core/features/workouts/domain/workout_place.dart';
import 'package:cat_calories_core/features/workouts/domain/workout_record.dart';

/// The payload is the record's JSON; the scope is its profile.
final class WorkoutRecordSyncAdapter<T extends WorkoutRecord>
    extends SyncAdapter<T> {
  @override
  final String entityType;
  final T Function(Map<String, dynamic> json) _fromJson;

  WorkoutRecordSyncAdapter(this.entityType, this._fromJson);

  @override
  Map<String, dynamic> toSyncPayload(T entity) => entity.toJson();

  @override
  T fromSyncPayload(Map<String, dynamic> json) => _fromJson(json);

  @override
  String extractIdentifier(T entity) => entity.id;

  @override
  String extractScope(T entity) => entity.profileId;

  @override
  DateTime extractUpdatedAt(T entity) => entity.updatedAt;
}

WorkoutRecordSyncAdapter<WorkoutPlace> workoutPlaceSyncAdapter() =>
    WorkoutRecordSyncAdapter('workout_place', WorkoutPlace.fromJson);

WorkoutRecordSyncAdapter<Exercise> exerciseSyncAdapter() =>
    WorkoutRecordSyncAdapter('exercise', Exercise.fromJson);

WorkoutRecordSyncAdapter<Equipment> equipmentSyncAdapter() =>
    WorkoutRecordSyncAdapter('equipment', Equipment.fromJson);

WorkoutRecordSyncAdapter<ExerciseEntry> exerciseEntrySyncAdapter() =>
    WorkoutRecordSyncAdapter('exercise_entry', ExerciseEntry.fromJson);

WorkoutRecordSyncAdapter<BodyMeasurement> bodyMeasurementSyncAdapter() =>
    WorkoutRecordSyncAdapter('body_measurement', BodyMeasurement.fromJson);
