import 'package:cat_calories/features/data_transfer/ui/transfer_files.dart';
import 'package:cat_calories_core/features/data_transfer/domain/import_plan.dart';
import 'package:cat_calories_core/features/data_transfer/domain/metrics_file.dart';
import 'package:cat_calories_core/features/data_transfer/domain/transfer_scope.dart';
import 'package:cat_calories_core/features/data_transfer/domain/workouts_file.dart';
import 'package:cat_calories_core/features/metrics/domain/day_metric_repository_interface.dart';
import 'package:cat_calories_core/features/workouts/domain/workout_repository_interfaces.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// What importing a picked file would do, or why it cannot be imported.
final class ImportPreview {
  final TransferScope scope;
  final List<TransferError> errors;
  final List<PlanGroup<Object>> groups;
  final Future<void> Function() _write;

  ImportPreview._(this.scope, this.errors, this.groups, this._write);

  ImportPreview.rejected(this.scope, this.errors)
      : groups = const [],
        _write = _nothing;

  static Future<void> _nothing() async {}

  bool get writesNothing =>
      errors.isNotEmpty || groups.every((group) => group.toWrite.isEmpty);

  int get toWrite => groups.fold(0, (sum, group) => sum + group.toWrite.length);
}

final class DataTransferRepositories {
  final WorkoutPlaceRepositoryInterface places;
  final EquipmentRepositoryInterface equipment;
  final ExerciseRepositoryInterface exercises;
  final ExerciseEntryRepositoryInterface entries;
  final DayMetricRepositoryInterface dayMetrics;
  final BodyMeasurementRepositoryInterface bodyMeasurements;

  const DataTransferRepositories({
    required this.places,
    required this.equipment,
    required this.exercises,
    required this.entries,
    required this.dayMetrics,
    required this.bodyMeasurements,
  });
}

/// The state is the scope being exported or imported, null when idle.
class DataTransferCubit extends Cubit<TransferScope?> {
  final DataTransferRepositories _repos;
  final TransferFiles _files;
  final String profileId;
  final DateTime Function() _now;

  DataTransferCubit(
    this._repos,
    this._files,
    this.profileId, {
    DateTime Function()? now,
  })  : _now = now ?? DateTime.now,
        super(null);

  /// Returns the saved file's path.
  Future<String> export(TransferScope scope) => _busy(scope, () async {
        final now = _now();
        final text = switch (scope) {
          TransferScope.workouts => buildWorkoutsFile(await _storedWorkouts(),
              profileId: profileId, now: now),
          TransferScope.metrics => buildMetricsFile(await _storedMetrics(),
              profileId: profileId, now: now),
        };

        return _files.share(transferFileName(scope.name, now), text);
      });

  /// Null when the user picked no file.
  Future<ImportPreview?> prepareImport(TransferScope scope) =>
      _busy(scope, () async {
        final text = await _files.pick();
        if (text == null) {
          return null;
        }
        try {
          return switch (scope) {
            TransferScope.workouts => await _planWorkouts(text),
            TransferScope.metrics => await _planMetrics(text),
          };
        } on TransferFileException catch (e) {
          return ImportPreview.rejected(scope, e.errors);
        }
      });

  Future<void> confirm(ImportPreview preview) =>
      _busy(preview.scope, preview._write);

  Future<ImportPreview> _planWorkouts(String text) async {
    final stored = await _storedWorkouts();
    final file = parseWorkoutsFile(text,
        profileId: profileId, stored: stored, now: _now());
    final plan = WorkoutsImportPlan(file, stored);

    return ImportPreview._(TransferScope.workouts, const [], plan.groups,
        () async {
      for (final place in plan.places.toWrite) {
        await _repos.places.save(place);
      }
      for (final exercise in plan.exercises.toWrite) {
        await _repos.exercises.save(exercise);
      }
      for (final equipment in plan.equipment.toWrite) {
        await _repos.equipment.save(equipment);
      }
      for (final entry in plan.entries.toWrite) {
        await _repos.entries.save(entry);
      }
    });
  }

  Future<ImportPreview> _planMetrics(String text) async {
    final file = parseMetricsFile(text, profileId: profileId, now: _now());
    final plan = MetricsImportPlan(file, await _storedMetrics());

    return ImportPreview._(TransferScope.metrics, const [], plan.groups,
        () async {
      for (final metric in plan.dayMetrics.toWrite) {
        await _repos.dayMetrics.save(metric);
      }
      for (final measurement in plan.bodyMeasurements.toWrite) {
        await _repos.bodyMeasurements.save(measurement);
      }
    });
  }

  /// Every profile's records, deleted ones included: a stored id of another
  /// profile or a deleted record must still be seen by the merge.
  Future<WorkoutRecords> _storedWorkouts() async => WorkoutRecords(
        places: await _repos.places.findAll(),
        equipment: await _repos.equipment.findAll(),
        exercises: await _repos.exercises.findAll(),
        entries: await _repos.entries.findAll(),
      );

  Future<MetricRecords> _storedMetrics() async => MetricRecords(
        dayMetrics: await _repos.dayMetrics.findAll(),
        bodyMeasurements: await _repos.bodyMeasurements.findAll(),
      );

  Future<T> _busy<T>(TransferScope scope, Future<T> Function() work) async {
    emit(scope);
    try {
      return await work();
    } finally {
      if (!isClosed) {
        emit(null);
      }
    }
  }
}
