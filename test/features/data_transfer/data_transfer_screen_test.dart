import 'dart:convert';

import 'package:cat_calories/features/data_transfer/ui/data_transfer_cubit.dart';
import 'package:cat_calories/features/data_transfer/ui/data_transfer_screen.dart';
import 'package:cat_calories/features/data_transfer/ui/transfer_files.dart';
import 'package:cat_calories_core/features/metrics/domain/day_metric_entry.dart';
import 'package:cat_calories_core/features/metrics/domain/day_metric_repository_interface.dart';
import 'package:cat_calories_core/features/profile/domain/profile.dart';
import 'package:cat_calories_core/features/workouts/domain/body_measurement.dart';
import 'package:cat_calories_core/features/workouts/domain/equipment.dart';
import 'package:cat_calories_core/features/workouts/domain/exercise.dart';
import 'package:cat_calories_core/features/workouts/domain/exercise_entry.dart';
import 'package:cat_calories_core/features/workouts/domain/workout_place.dart';
import 'package:cat_calories_core/features/workouts/domain/workout_record.dart';
import 'package:cat_calories_core/features/workouts/domain/workout_repository_interfaces.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

class _Memory<T extends WorkoutRecord> {
  final Map<String, T> rows = {};

  Future<List<T>> findAll() async => rows.values.toList();

  Future<List<T>> fetchByProfile(String profileId) async =>
      rows.values.where((row) => row.profileId == profileId).toList();

  Future<T?> find(String id) async => rows[id];

  Future<void> save(T record) async => rows[record.id] = record;

  Future<void> delete(T record) async => rows.remove(record.id);

  Future<void> purge(String id) async => rows.remove(id);
}

class _Places extends _Memory<WorkoutPlace>
    implements WorkoutPlaceRepositoryInterface {}

class _Equipment extends _Memory<Equipment>
    implements EquipmentRepositoryInterface {}

class _Exercises extends _Memory<Exercise>
    implements ExerciseRepositoryInterface {}

class _Measurements extends _Memory<BodyMeasurement>
    implements BodyMeasurementRepositoryInterface {}

class _Entries extends _Memory<ExerciseEntry>
    implements ExerciseEntryRepositoryInterface {
  @override
  Future<List<ExerciseEntry>> fetchByExercise(
          String profileId, String exerciseId) async =>
      const [];

  @override
  Future<ExerciseEntry?> findLatest(String profileId) async => null;
}

class _DayMetrics implements DayMetricRepositoryInterface {
  final Map<String, DayMetricEntry> rows = {};

  @override
  Future<List<DayMetricEntry>> findAll() async => rows.values.toList();

  @override
  Future<List<DayMetricEntry>> fetchByProfile(Profile profile) async =>
      rows.values.toList();

  @override
  Future<DayMetricEntry?> find(String id) async => rows[id];

  @override
  Future<void> save(DayMetricEntry entry) async => rows[entry.id] = entry;

  @override
  Future<void> delete(DayMetricEntry entry) async => rows.remove(entry.id);

  @override
  Future<void> purge(String id) async => rows.remove(id);
}

final class _Files implements TransferFiles {
  String? text;

  _Files(this.text);

  @override
  Future<String> share(String fileName, String text) async => fileName;

  @override
  Future<String?> pick() async => text;
}

void main() {
  late _Entries entries;
  late _Exercises exercises;

  setUp(() {
    entries = _Entries();
    exercises = _Exercises();
  });

  Future<void> pump(WidgetTester tester, String? file,
      {double height = 800}) async {
    tester.view.physicalSize = Size(360, height);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final cubit = DataTransferCubit(
      DataTransferRepositories(
        places: _Places(),
        equipment: _Equipment(),
        exercises: exercises,
        entries: entries,
        dayMetrics: _DayMetrics(),
        bodyMeasurements: _Measurements(),
      ),
      _Files(file),
      'p1',
      now: () => DateTime(2026, 11, 29, 20),
    );
    addTearDown(cubit.close);
    await tester.pumpWidget(MaterialApp(
      home: BlocProvider.value(value: cubit, child: const DataTransferView()),
    ));
  }

  String workouts(List<Map<String, Object?>> entryList) => jsonEncode({
        'format': 'cat_calories.workouts',
        'version': 1,
        'exercises': [
          {'id': 'bench', 'name': 'Bench press'},
        ],
        'entries': entryList,
      });

  final oneEntry = workouts([
    {'id': 'e1', 'exercise_id': 'bench', 'performed_at': '2026-03-14T18:30'},
  ]);

  Future<void> tapImport(WidgetTester tester, int card) async {
    await tester.tap(find.text('Import').at(card));
    await tester.pumpAndSettle();
  }

  testWidgets('the preview counts a first import and Import writes it',
      (tester) async {
    await pump(tester, oneEntry);

    await tapImport(tester, 0);

    expect(find.text('Import workouts'), findsOneWidget);
    expect(find.text('1 new · 0 updated · 0 unchanged'), findsNWidgets(2));
    expect(find.text('0 new · 0 updated · 0 unchanged'), findsNWidgets(2));
    expect(entries.rows, isEmpty);

    await tester.tap(find.descendant(
        of: find.byType(BottomSheet),
        matching: find.widgetWithText(FilledButton, 'Import')));
    await tester.pumpAndSettle();

    expect(entries.rows.keys, ['e1']);
    expect(exercises.rows.keys, ['bench']);
    expect(find.text('Imported 2 records'), findsOneWidget);
  });

  testWidgets('cancel writes nothing', (tester) async {
    await pump(tester, oneEntry);
    await tapImport(tester, 0);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(entries.rows, isEmpty);
    expect(exercises.rows, isEmpty);
  });

  testWidgets('a broken file lists its problems and cannot be imported',
      (tester) async {
    await pump(
        tester,
        workouts([
          {'id': 'e1', 'exercise_id': 'squat', 'performed_at': 1},
          {'id': 'e2', 'exercise_id': 'bench'},
        ]));

    await tapImport(tester, 0);

    expect(find.text('Not imported: 2 problems'), findsOneWidget);
    expect(find.textContaining('entries[0] (id e1): exercise_id "squat"'),
        findsOneWidget);
    expect(find.textContaining('performed_at is missing'), findsOneWidget);
    expect(
        find.descendant(
            of: find.byType(BottomSheet),
            matching: find.widgetWithText(FilledButton, 'Import')),
        findsNothing);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    expect(entries.rows, isEmpty);
  });

  testWidgets('a metrics file in the workouts import is rejected',
      (tester) async {
    await pump(
        tester, jsonEncode({'format': 'cat_calories.metrics', 'version': 1}));

    await tapImport(tester, 0);

    expect(find.textContaining('found a Metrics file'), findsOneWidget);
  });

  testWidgets('nothing overflows at 360 px', (tester) async {
    final many = workouts([
      for (var i = 0; i < 40; i++)
        {'id': 'e$i', 'exercise_id': 'missing exercise $i', 'performed_at': 1},
    ]);
    await pump(tester, many, height: 640);
    expect(tester.takeException(), isNull);

    await tapImport(tester, 0);

    expect(tester.takeException(), isNull);
    expect(find.text('Not imported: 40 problems'), findsOneWidget);
  });
}
