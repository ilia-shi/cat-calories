import 'package:cat_calories/features/workouts/ui/entry/exercise_entry_cubit.dart';
import 'package:cat_calories/features/workouts/ui/entry/exercise_entry_screen.dart';
import 'package:cat_calories/features/workouts/ui/workouts_cubit.dart';
import 'package:cat_calories/features/workouts/ui/workouts_screen.dart';
import 'package:cat_calories_core/features/workouts/domain/equipment.dart';
import 'package:cat_calories_core/features/workouts/domain/exercise.dart';
import 'package:cat_calories_core/features/workouts/domain/exercise_entry.dart';
import 'package:cat_calories_core/features/workouts/domain/exercise_set.dart';
import 'package:cat_calories_core/features/workouts/domain/workout_place.dart';
import 'package:cat_calories_core/features/workouts/domain/workout_repository_interfaces.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

class _MemoryEntries implements ExerciseEntryRepositoryInterface {
  final Map<String, ExerciseEntry> rows = {};

  List<ExerciseEntry> get _live =>
      rows.values.where((entry) => !entry.isDeleted).toList();

  @override
  Future<List<ExerciseEntry>> findAll() async => rows.values.toList();

  @override
  Future<List<ExerciseEntry>> fetchByProfile(String profileId) async => _live;

  @override
  Future<List<ExerciseEntry>> fetchByExercise(
          String profileId, String exerciseId) async =>
      _live.where((entry) => entry.exerciseId == exerciseId).toList();

  @override
  Future<ExerciseEntry?> findLatest(String profileId) async => null;

  @override
  Future<ExerciseEntry?> find(String id) async => rows[id];

  @override
  Future<void> save(ExerciseEntry record) async => rows[record.id] = record;

  @override
  Future<void> delete(ExerciseEntry record) async => rows.remove(record.id);

  @override
  Future<void> purge(String id) async => rows.remove(id);
}

class _Exercises implements ExerciseRepositoryInterface {
  final List<Exercise> items;

  _Exercises(this.items);

  @override
  Future<List<Exercise>> fetchByProfile(String profileId) async => items;

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

class _NoPlaces implements WorkoutPlaceRepositoryInterface {
  @override
  Future<List<WorkoutPlace>> fetchByProfile(String profileId) async => [];

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

class _NoEquipment implements EquipmentRepositoryInterface {
  @override
  Future<List<Equipment>> fetchByProfile(String profileId) async => [];

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

void main() {
  Exercise exercise(String id, String name) => Exercise(
        id: id,
        profileId: 'p1',
        name: name,
        createdAt: DateTime(2026),
        updatedAt: DateTime(2026),
      );

  final bench = exercise('bench', 'Bench press');
  final row = exercise('row', 'Row');
  final lastSet = DateTime(2026, 11, 28, 16, 6);

  late _MemoryEntries repository;
  late DateTime now;

  setUp(() {
    repository = _MemoryEntries();
    repository.save(ExerciseEntry(
      id: 'bench-entry',
      profileId: 'p1',
      exerciseId: bench.id,
      performedAt: DateTime(2026, 11, 28, 16),
      sets: [
        ExerciseSet(completedAt: DateTime(2026, 11, 28, 16), reps: 10),
        ExerciseSet(completedAt: lastSet, reps: 10),
      ],
      createdAt: lastSet,
      updatedAt: lastSet,
    ));
  });

  void sizeView(WidgetTester tester) {
    tester.view.physicalSize = const Size(360, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  Future<void> openNewRowEntry(WidgetTester tester) async {
    sizeView(tester);
    final cubit = ExerciseEntryCubit(
      repository,
      row,
      ExerciseEntry.create(profileId: 'p1', exerciseId: row.id, now: now),
      isSaved: false,
      now: () => now,
    );
    addTearDown(cubit.close);
    await cubit.load();
    await tester.pumpWidget(MaterialApp(
      home: BlocProvider.value(
        value: cubit,
        child: ExerciseEntryView(
          catalog: WorkoutCatalog(exercises: {row.id: row, bench.id: bench}),
        ),
      ),
    ));
    await tester.pump();
  }

  testWidgets('the next exercise shows the rest since the previous one',
      (tester) async {
    now = lastSet.add(const Duration(seconds: 72));
    await openNewRowEntry(tester);

    expect(find.text('rest 1:12'), findsOneWidget);

    now = now.add(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));

    expect(find.text('rest 1:13'), findsOneWidget);
  });

  testWidgets('saving a set restarts the count', (tester) async {
    now = lastSet.add(const Duration(minutes: 2, seconds: 40));
    await openNewRowEntry(tester);
    expect(find.text('rest 2:40'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Set'));
    await tester.pump();

    expect(find.text('rest 0:00'), findsOneWidget);
  });

  testWidgets('the stopwatch is gone once the workout is over',
      (tester) async {
    now = lastSet.add(const Duration(minutes: 60, seconds: 1));
    await openNewRowEntry(tester);

    expect(find.textContaining(RegExp(r'^rest ')), findsNothing);
  });

  testWidgets('the Workouts screen shows the time since the last set',
      (tester) async {
    sizeView(tester);
    now = lastSet.add(const Duration(seconds: 72));
    final cubit = WorkoutsCubit(repository, _Exercises([bench, row]),
        _NoPlaces(), _NoEquipment(), 'p1',
        now: () => now);
    addTearDown(cubit.close);
    await cubit.load();
    await tester.pumpWidget(MaterialApp(
      home: BlocProvider.value(value: cubit, child: const WorkoutsView()),
    ));
    await tester.pump();

    expect(find.text('since last set 1:12'), findsOneWidget);
    expect(tester.takeException(), isNull);

    now = lastSet.add(const Duration(minutes: 61));
    await tester.pump(const Duration(seconds: 1));

    expect(find.textContaining('since last set'), findsNothing);
  });
}
