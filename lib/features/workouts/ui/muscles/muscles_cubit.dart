import 'package:cat_calories_core/features/calorie_tracking/domain/record_day.dart';
import 'package:cat_calories_core/features/workouts/domain/body_measurement.dart';
import 'package:cat_calories_core/features/workouts/domain/exercise.dart';
import 'package:cat_calories_core/features/workouts/domain/exercise_entry.dart';
import 'package:cat_calories_core/features/workouts/domain/muscle_group.dart';
import 'package:cat_calories_core/features/workouts/domain/muscle_load.dart';
import 'package:cat_calories_core/features/workouts/domain/workout_repository_interfaces.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

final class MusclesState {
  final bool isLoading;

  /// The last day of the selected window.
  final DateTime windowEnd;
  final List<ExerciseEntry> entries;
  final Map<String, Exercise> exercises;
  final List<BodyMeasurement> measurements;

  /// Oldest first; the last one is the selected window.
  final List<MuscleLoad> trend;

  const MusclesState({
    required this.isLoading,
    required this.windowEnd,
    required this.entries,
    required this.exercises,
    required this.measurements,
    required this.trend,
  });

  MusclesState.loading(DateTime today)
      : isLoading = true,
        windowEnd = dayOf(today),
        entries = const [],
        exercises = const {},
        measurements = const [],
        trend = const [];

  MuscleLoad get load => trend.isEmpty ? const MuscleLoad({}, 0) : trend.last;

  DateTime get windowStart => loadWindowStart(windowEnd);

  /// The first day of the oldest trend window.
  DateTime get trendStart => loadWindowStart(trendWindowEnds(windowEnd).first);

  MeasurementTrend? measurementOf(
    BodyMeasurementKind kind,
    MeasurementSide? side,
  ) =>
      measurementTrend(
        measurements: measurements,
        kind: kind,
        side: side,
        since: trendStart,
        until: windowEnd,
      );

  /// Done entries in the selected window that count for [muscle].
  List<ExerciseEntry> entriesFor(MuscleGroup muscle) {
    final start = windowStart;

    return entries.where((entry) {
      final day = dayOf(entry.start);

      return entry.status == EntryStatus.done &&
          !day.isBefore(start) &&
          !day.isAfter(windowEnd) &&
          exercises[entry.exerciseId]?.roleOf(muscle) != null;
    }).toList()
      ..sort((a, b) => b.start.compareTo(a.start));
  }
}

class MusclesCubit extends Cubit<MusclesState> {
  final ExerciseEntryRepositoryInterface _entries;
  final ExerciseRepositoryInterface _exercises;
  final BodyMeasurementRepositoryInterface _measurements;
  final String profileId;
  final DateTime Function() _now;

  MusclesCubit(
    this._entries,
    this._exercises,
    this._measurements,
    this.profileId, {
    DateTime Function()? now,
  })  : _now = now ?? DateTime.now,
        super(MusclesState.loading((now ?? DateTime.now)()));

  DateTime get today => dayOf(_now());

  bool get canGoForward => state.windowEnd.isBefore(today);

  Future<void> load() async {
    final entries = await _entries.fetchByProfile(profileId);
    final exercises = await _exercises.fetchByProfile(profileId);
    final measurements = await _measurements.fetchByProfile(profileId);
    _emit(
      state.windowEnd,
      entries,
      {for (final exercise in exercises) exercise.id: exercise},
      measurements,
    );
  }

  /// Moves the window by [windows] × 7 days, never past today.
  void shift(int windows) {
    final end = state.windowEnd;
    var next =
        DateTime(end.year, end.month, end.day + windows * loadWindowDays);
    if (next.isAfter(today)) {
      next = today;
    }
    _emit(next, state.entries, state.exercises, state.measurements);
  }

  Future<void> saveMeasurements(
    List<BodyMeasurement> saved,
    List<BodyMeasurement> cleared,
  ) async {
    for (final measurement in saved) {
      await _measurements.save(measurement);
    }
    for (final measurement in cleared) {
      await _measurements.delete(measurement);
    }
    await load();
  }

  void _emit(
    DateTime windowEnd,
    List<ExerciseEntry> entries,
    Map<String, Exercise> exercises,
    List<BodyMeasurement> measurements,
  ) {
    emit(MusclesState(
      isLoading: false,
      windowEnd: windowEnd,
      entries: entries,
      exercises: exercises,
      measurements: measurements,
      trend: muscleLoadTrend(
        entries: entries,
        exercises: exercises,
        windowEnd: windowEnd,
      ),
    ));
  }
}
