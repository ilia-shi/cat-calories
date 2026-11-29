import 'package:cat_calories_core/features/data_transfer/domain/metrics_file.dart';
import 'package:cat_calories_core/features/data_transfer/domain/workouts_file.dart';
import 'package:cat_calories_core/features/metrics/domain/day_metric_entry.dart';
import 'package:cat_calories_core/features/workouts/domain/body_measurement.dart';
import 'package:cat_calories_core/features/workouts/domain/equipment.dart';
import 'package:cat_calories_core/features/workouts/domain/exercise.dart';
import 'package:cat_calories_core/features/workouts/domain/exercise_entry.dart';
import 'package:cat_calories_core/features/workouts/domain/workout_place.dart';
import 'package:cat_calories_core/features/workouts/domain/workout_record.dart';

/// What importing one record type does: the same rule as sync, a later
/// `updated_at` wins and a stored record, deleted or not, wins a tie.
final class PlanGroup<T> {
  final String title;
  final List<T> added;
  final List<T> updated;
  final int unchanged;

  const PlanGroup(this.title, this.added, this.updated, this.unchanged);

  factory PlanGroup.of(
    String title,
    List<T> incoming,
    List<T> stored,
    String Function(T) idOf,
    DateTime Function(T) updatedAtOf,
  ) {
    final storedById = {for (final record in stored) idOf(record): record};
    final added = <T>[];
    final updated = <T>[];
    var unchanged = 0;
    for (final record in incoming) {
      final existing = storedById[idOf(record)];
      if (existing == null) {
        added.add(record);
      } else if (updatedAtOf(record).isAfter(updatedAtOf(existing))) {
        updated.add(record);
      } else {
        unchanged++;
      }
    }

    return PlanGroup(title, added, updated, unchanged);
  }

  List<T> get toWrite => [...added, ...updated];
}

PlanGroup<T> _workoutGroup<T extends WorkoutRecord>(
  String title,
  List<T> incoming,
  List<T> stored,
) =>
    PlanGroup.of(title, incoming, stored, (r) => r.id, (r) => r.updatedAt);

/// Groups in the order they are written, so a reference is stored before the
/// record that points at it.
final class WorkoutsImportPlan {
  final PlanGroup<WorkoutPlace> places;
  final PlanGroup<Exercise> exercises;
  final PlanGroup<Equipment> equipment;
  final PlanGroup<ExerciseEntry> entries;

  WorkoutsImportPlan(WorkoutRecords file, WorkoutRecords stored)
      : places = _workoutGroup('Places', file.places, stored.places),
        exercises =
            _workoutGroup('Exercises', file.exercises, stored.exercises),
        equipment =
            _workoutGroup('Equipment', file.equipment, stored.equipment),
        entries = _workoutGroup('Entries', file.entries, stored.entries);

  List<PlanGroup<Object>> get groups => [places, exercises, equipment, entries];
}

final class MetricsImportPlan {
  final PlanGroup<DayMetricEntry> dayMetrics;
  final PlanGroup<BodyMeasurement> bodyMeasurements;

  MetricsImportPlan(MetricRecords file, MetricRecords stored)
      : dayMetrics = PlanGroup.of('Day metrics', file.dayMetrics,
            stored.dayMetrics, (r) => r.id, (r) => r.updatedAt),
        bodyMeasurements = _workoutGroup('Body measurements',
            file.bodyMeasurements, stored.bodyMeasurements);

  List<PlanGroup<Object>> get groups => [dayMetrics, bodyMeasurements];
}

/// True when importing would write nothing.
bool writesNothing(List<PlanGroup<Object>> groups) =>
    groups.every((group) => group.toWrite.isEmpty);
