import 'dart:convert';

import 'package:cat_calories/database/database_client.dart';
import 'package:cat_calories_core/features/workouts/domain/body_measurement.dart';
import 'package:cat_calories_core/features/workouts/domain/equipment.dart';
import 'package:cat_calories_core/features/workouts/domain/exercise.dart';
import 'package:cat_calories_core/features/workouts/domain/exercise_entry.dart';
import 'package:cat_calories_core/features/workouts/domain/workout_place.dart';
import 'package:cat_calories_core/features/workouts/domain/workout_record.dart';
import 'package:cat_calories_core/features/workouts/domain/workout_repository_interfaces.dart';

/// A table whose columns are the record's JSON keys.
class WorkoutRecordRepository<T extends WorkoutRecord>
    implements WorkoutRecordRepositoryInterface<T> {
  final DatabaseClient db;
  final String tableName;
  final T Function(Map<String, dynamic> json) _fromJson;

  WorkoutRecordRepository(this.db, this.tableName, this._fromJson);

  T fromRow(Map<String, dynamic> row) => _fromJson(row);

  Map<String, dynamic> toRow(T record) => record.toJson();

  @override
  Future<List<T>> findAll() async {
    final rows = await db.query(tableName);

    return rows.map(fromRow).toList();
  }

  @override
  Future<List<T>> fetchByProfile(String profileId) async {
    final rows = await db.query(tableName,
        where: 'profile_id = ? AND deleted_at IS NULL', whereArgs: [profileId]);

    return rows.map(fromRow).toList();
  }

  @override
  Future<T?> find(String id) async {
    final rows =
        await db.query(tableName, where: 'id = ?', whereArgs: [id], limit: 1);

    return rows.isEmpty ? null : fromRow(rows.first);
  }

  @override
  Future<void> save(T record) => _write(toRow(record));

  @override
  Future<void> delete(T record) {
    final now = DateTime.now().millisecondsSinceEpoch;

    return _write(toRow(record)
      ..['updated_at'] = now
      ..['deleted_at'] = now);
  }

  @override
  Future<void> purge(String id) async {
    await db.delete(tableName, where: 'id = ?', whereArgs: [id]);
  }

  Future<void> _write(Map<String, dynamic> row) async {
    final id = row['id'] as String;
    final existing =
        await db.query(tableName, where: 'id = ?', whereArgs: [id], limit: 1);
    if (existing.isEmpty) {
      await db.insert(tableName, row);
      return;
    }

    row['created_at'] = existing.first['created_at'];
    await db.update(tableName, row, where: 'id = ?', whereArgs: [id]);
  }
}

class WorkoutPlaceRepository extends WorkoutRecordRepository<WorkoutPlace>
    implements WorkoutPlaceRepositoryInterface {
  WorkoutPlaceRepository(DatabaseClient db)
      : super(db, 'workout_places', WorkoutPlace.fromJson);
}

/// Muscles live in the `muscles_json` column; the record's JSON has them as
/// `muscles`.
class ExerciseRepository extends WorkoutRecordRepository<Exercise>
    implements ExerciseRepositoryInterface {
  ExerciseRepository(DatabaseClient db)
      : super(db, 'exercises', Exercise.fromJson);

  @override
  Exercise fromRow(Map<String, dynamic> row) {
    final json = Map<String, dynamic>.from(row)
      ..['muscles'] = jsonDecode(row['muscles_json'] as String? ?? '[]')
      ..remove('muscles_json');

    return Exercise.fromJson(json);
  }

  @override
  Map<String, dynamic> toRow(Exercise record) {
    final json = record.toJson();
    json['muscles_json'] = jsonEncode(json.remove('muscles'));

    return json;
  }
}

class BodyMeasurementRepository extends WorkoutRecordRepository<BodyMeasurement>
    implements BodyMeasurementRepositoryInterface {
  BodyMeasurementRepository(DatabaseClient db)
      : super(db, 'body_measurements', BodyMeasurement.fromJson);
}

class EquipmentRepository extends WorkoutRecordRepository<Equipment>
    implements EquipmentRepositoryInterface {
  EquipmentRepository(DatabaseClient db)
      : super(db, 'equipment', Equipment.fromJson);
}

/// Sets live in the `sets_json` column; the record's JSON has them as `sets`.
class ExerciseEntryRepository extends WorkoutRecordRepository<ExerciseEntry>
    implements ExerciseEntryRepositoryInterface {
  ExerciseEntryRepository(DatabaseClient db)
      : super(db, 'exercise_entries', ExerciseEntry.fromJson);

  @override
  ExerciseEntry fromRow(Map<String, dynamic> row) {
    final json = Map<String, dynamic>.from(row)
      ..['sets'] = jsonDecode(row['sets_json'] as String? ?? '[]')
      ..remove('sets_json');

    return ExerciseEntry.fromJson(json);
  }

  @override
  Map<String, dynamic> toRow(ExerciseEntry record) {
    final json = record.toJson();
    json['sets_json'] = jsonEncode(json.remove('sets'));

    return json;
  }

  @override
  Future<List<ExerciseEntry>> fetchByExercise(
    String profileId,
    String exerciseId,
  ) async {
    final rows = await db.query(tableName,
        where: 'profile_id = ? AND exercise_id = ? AND deleted_at IS NULL',
        whereArgs: [profileId, exerciseId],
        orderBy: 'performed_at DESC');

    return rows.map(fromRow).toList();
  }

  @override
  Future<ExerciseEntry?> findLatest(String profileId) async {
    final rows = await db.query(tableName,
        where: 'profile_id = ? AND deleted_at IS NULL',
        whereArgs: [profileId],
        orderBy: 'performed_at DESC',
        limit: 1);

    return rows.isEmpty ? null : fromRow(rows.first);
  }
}
