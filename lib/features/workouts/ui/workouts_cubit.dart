import 'package:cat_calories_core/features/workouts/domain/equipment.dart';
import 'package:cat_calories_core/features/workouts/domain/exercise.dart';
import 'package:cat_calories_core/features/workouts/domain/exercise_entry.dart';
import 'package:cat_calories_core/features/workouts/domain/workout.dart';
import 'package:cat_calories_core/features/workouts/domain/workout_place.dart';
import 'package:cat_calories_core/features/workouts/domain/workout_repository_interfaces.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Everything the diary screens look up by id.
final class WorkoutCatalog {
  final Map<String, Exercise> exercises;
  final Map<String, WorkoutPlace> places;
  final Map<String, Equipment> equipment;

  /// Not deleted, newest first.
  final List<ExerciseEntry> entries;

  const WorkoutCatalog({
    this.exercises = const {},
    this.places = const {},
    this.equipment = const {},
    this.entries = const [],
  });

  /// Not archived, the most recently done first, then by name.
  List<Exercise> get pickableExercises {
    final lastDone = <String, DateTime>{};
    for (final entry in entries) {
      final known = lastDone[entry.exerciseId];
      if (known == null || entry.start.isAfter(known)) {
        lastDone[entry.exerciseId] = entry.start;
      }
    }

    return exercises.values.where((exercise) => !exercise.isArchived).toList()
      ..sort((a, b) {
        final at = lastDone[a.id];
        final bt = lastDone[b.id];
        if (at != null && bt != null) {
          return bt.compareTo(at);
        }
        if (at != null || bt != null) {
          return at != null ? -1 : 1;
        }

        return a.name.toLowerCase().compareTo(b.name.toLowerCase());
      });
  }

  List<WorkoutPlace> get pickablePlaces =>
      places.values.where((place) => !place.isArchived).toList()
        ..sort((a, b) => a.name.compareTo(b.name));

  /// Equipment of [placeId], the one used for [exerciseId] first.
  List<Equipment> equipmentAt(String placeId, {String? exerciseId}) =>
      equipment.values
          .where((item) => item.placeId == placeId && !item.isArchived)
          .toList()
        ..sort((a, b) {
          final aMatch = a.exerciseId == exerciseId ? 0 : 1;
          final bMatch = b.exerciseId == exerciseId ? 0 : 1;

          return aMatch != bMatch ? aMatch - bMatch : a.name.compareTo(b.name);
        });

  /// The place of the latest entry, pre-selected for a new one.
  String? get lastPlaceId {
    for (final entry in entries) {
      final id = entry.placeId;
      if (id != null && places[id]?.isArchived == false) {
        return id;
      }
    }

    return null;
  }
}

final class WorkoutsState {
  final bool isLoading;
  final List<Workout> workouts;
  final WorkoutCatalog catalog;

  const WorkoutsState({
    required this.isLoading,
    required this.workouts,
    required this.catalog,
  });

  const WorkoutsState.loading()
      : isLoading = true,
        workouts = const [],
        catalog = const WorkoutCatalog();
}

class WorkoutsCubit extends Cubit<WorkoutsState> {
  final ExerciseEntryRepositoryInterface _entries;
  final ExerciseRepositoryInterface _exercises;
  final WorkoutPlaceRepositoryInterface _places;
  final EquipmentRepositoryInterface _equipment;
  final String profileId;
  final DateTime Function() _now;

  WorkoutsCubit(
    this._entries,
    this._exercises,
    this._places,
    this._equipment,
    this.profileId, {
    DateTime Function()? now,
  })  : _now = now ?? DateTime.now,
        super(const WorkoutsState.loading());

  DateTime now() => _now();

  Future<void> load() async {
    final entries = await _entries.fetchByProfile(profileId);
    final exercises = await _exercises.fetchByProfile(profileId);
    final places = await _places.fetchByProfile(profileId);
    final equipment = await _equipment.fetchByProfile(profileId);
    entries.sort((a, b) => b.start.compareTo(a.start));

    emit(WorkoutsState(
      isLoading: false,
      workouts: groupWorkouts(entries),
      catalog: WorkoutCatalog(
        exercises: {for (final item in exercises) item.id: item},
        places: {for (final item in places) item.id: item},
        equipment: {for (final item in equipment) item.id: item},
        entries: entries,
      ),
    ));
  }

  Future<Exercise> createExercise(String name) async {
    final exercise =
        Exercise.create(profileId: profileId, name: name, now: _now());
    await _exercises.save(exercise);
    await load();

    return exercise;
  }

  Future<WorkoutPlace> createPlace(String name) async {
    final place =
        WorkoutPlace.create(profileId: profileId, name: name, now: _now());
    await _places.save(place);
    await load();

    return place;
  }

  Future<Equipment> createEquipment(
    String placeId,
    String name, {
    String? exerciseId,
  }) async {
    final item = Equipment.create(
      profileId: profileId,
      placeId: placeId,
      name: name,
      exerciseId: exerciseId,
      now: _now(),
    );
    await _equipment.save(item);
    await load();

    return item;
  }

  Future<void> saveExercise(Exercise exercise) async {
    await _exercises.save(exercise);
    await load();
  }

  Future<void> savePlace(WorkoutPlace place) async {
    await _places.save(place);
    await load();
  }

  Future<void> saveEquipment(Equipment item) async {
    await _equipment.save(item);
    await load();
  }
}
