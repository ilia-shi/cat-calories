import 'package:cat_calories/features/workouts/ui/entry/exercise_entry_cubit.dart';
import 'package:cat_calories/features/workouts/ui/entry/exercise_entry_screen.dart';
import 'package:cat_calories/features/workouts/ui/workout_card.dart';
import 'package:cat_calories/features/workouts/ui/workouts_cubit.dart';
import 'package:cat_calories_core/features/workouts/domain/exercise.dart';
import 'package:cat_calories_core/features/workouts/domain/exercise_entry.dart';
import 'package:cat_calories_core/features/workouts/domain/exercise_set.dart';
import 'package:cat_calories_core/features/workouts/domain/set_format.dart';
import 'package:cat_calories_core/features/workouts/domain/workout.dart';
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
      _live.where((entry) => entry.exerciseId == exerciseId).toList()
        ..sort((a, b) => b.performedAt.compareTo(a.performedAt));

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

void main() {
  final exercise = Exercise(
    id: 'x1',
    profileId: 'p1',
    name: 'Incline Chest Press Machine with a rather long name',
    techniqueNote: 'Press the back in, do not tense',
    createdAt: DateTime(2026),
    updatedAt: DateTime(2026),
  );
  final catalog = WorkoutCatalog(exercises: {exercise.id: exercise});

  late _MemoryEntries repository;

  ExerciseEntry entry(String id, DateTime at, List<ExerciseSet> sets,
          {EntryStatus status = EntryStatus.done, String? reason}) =>
      ExerciseEntry(
        id: id,
        profileId: 'p1',
        exerciseId: 'x1',
        performedAt: at,
        status: status,
        skipReason: reason,
        sets: sets,
        createdAt: at,
        updatedAt: at,
      );

  setUp(() => repository = _MemoryEntries());

  Future<ExerciseEntryCubit> pumpEntry(
    WidgetTester tester, {
    ExerciseEntry? current,
    double height = 2400,
  }) async {
    tester.view.physicalSize = Size(360, height);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final opened = current ??
        ExerciseEntry.create(
            profileId: 'p1', exerciseId: 'x1', now: DateTime.now());
    final cubit = ExerciseEntryCubit(repository, exercise, opened,
        isSaved: current != null);
    addTearDown(cubit.close);
    await cubit.load();
    await tester.pumpWidget(MaterialApp(
      home: BlocProvider.value(
        value: cubit,
        child: ExerciseEntryView(catalog: catalog),
      ),
    ));
    await tester.pump();

    return cubit;
  }

  testWidgets('repeating last time takes one tap', (tester) async {
    await repository.save(entry('old', DateTime(2026, 11, 21, 16), const [
      ExerciseSet(
          side: SetSide.both,
          reps: 12,
          weight: 32.5,
          weightUnit: WeightUnit.kg,
          implements: 2),
    ]));
    final cubit = await pumpEntry(tester);

    await tester.tap(find.widgetWithText(FilledButton, 'Set'));
    await tester.pump();

    final saved = repository.rows[cubit.state.entry.id]!;
    expect(saved.sets.single.completedAt, isNotNull);
    expect(formatSet(saved.sets.single), 'L+R 12 × 32.5+32.5 kg');
    expect(find.text('L+R 12 × 32.5+32.5 kg'), findsNWidgets(2));
  });

  testWidgets('reps and weight are labelled above their fields',
      (tester) async {
    await pumpEntry(tester);

    expect(find.text('Reps'), findsOneWidget);
    expect(find.text('Weight'), findsOneWidget);

    await tester.tap(find.text('kg').first);
    await tester.pump();

    expect(find.text('Weight, kg'), findsOneWidget);
    final label = tester.getRect(find.text('Reps'));
    final field = tester.getRect(find.byType(TextField).first);
    expect(label.bottom, lessThanOrEqualTo(field.top));
  });

  testWidgets('a left set is followed by a right set', (tester) async {
    final cubit = await pumpEntry(tester);

    await tester.tap(find.text('L').first);
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Set'));
    await tester.pump();

    expect(cubit.state.entry.sets.single.side, SetSide.left);
    expect(cubit.state.draft.side, SetSide.right);
  });

  testWidgets('sets without numbers are added and shown', (tester) async {
    final cubit = await pumpEntry(tester);

    await tester.tap(find.text('Add sets without numbers'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('To failure'));
    await tester.tap(find.text('Add'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(cubit.state.entry.sets, hasLength(3));
    expect(cubit.state.entry.sets.every((set) => set.isToFailure), isTrue);
    expect(find.text('RIR 0'), findsNWidgets(3));
  });

  testWidgets('an unknown unit is shown with a question mark', (tester) async {
    await pumpEntry(tester,
        current: entry('e1', DateTime(2026, 2, 16, 19), const [
          ExerciseSet(reps: 14, weight: 15),
        ]));

    expect(find.text('14 × 15 ?'), findsOneWidget);
  });

  testWidgets('nothing overflows at 360 px', (tester) async {
    await pumpEntry(tester,
        height: 800,
        current: entry('e1', DateTime(2026, 11, 28, 16), [
          ExerciseSet(
            completedAt: DateTime(2026, 11, 28, 16, 22),
            side: SetSide.both,
            reps: 22,
            weight: 36.25,
            weightUnit: WeightUnit.kg,
            implements: 2,
            rirMin: 2,
            rirMax: 4,
            loadNote: 'double black band, backpack 5 kg',
            note: 'Stopped because of tingling in the left heel',
          ),
        ]));

    expect(tester.takeException(), isNull);
  });

  testWidgets('skipped and not counted entries look different', (tester) async {
    final at = DateTime(2026, 11, 28, 16);
    final workout = Workout([
      entry('a', at, const [ExerciseSet(reps: 8)],
          status: EntryStatus.skipped, reason: 'busy'),
      entry('b', at.add(const Duration(minutes: 5)),
          const [ExerciseSet(reps: 10)],
          status: EntryStatus.notCounted),
    ]);
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body:
            WorkoutCard(workout: workout, catalog: catalog, onEntryTap: (_) {}),
      ),
    ));

    expect(find.text('skipped: busy'), findsOneWidget);
    final struck = tester.widget<Text>(find.text('10'));
    expect(struck.style?.decoration, TextDecoration.lineThrough);
  });
}
