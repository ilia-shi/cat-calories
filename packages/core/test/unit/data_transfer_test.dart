import 'dart:convert';
import 'dart:io';

import 'package:cat_calories_core/features/data_transfer/domain/import_plan.dart';
import 'package:cat_calories_core/features/data_transfer/domain/metrics_file.dart';
import 'package:cat_calories_core/features/data_transfer/domain/transfer_ids.dart';
import 'package:cat_calories_core/features/data_transfer/domain/transfer_scope.dart';
import 'package:cat_calories_core/features/data_transfer/domain/transfer_time.dart';
import 'package:cat_calories_core/features/data_transfer/domain/workouts_file.dart';
import 'package:cat_calories_core/features/metrics/domain/day_metric.dart';
import 'package:cat_calories_core/features/metrics/domain/day_metric_entry.dart';
import 'package:cat_calories_core/features/workouts/domain/body_measurement.dart';
import 'package:cat_calories_core/features/workouts/domain/equipment.dart';
import 'package:cat_calories_core/features/workouts/domain/exercise.dart';
import 'package:cat_calories_core/features/workouts/domain/exercise_entry.dart';
import 'package:cat_calories_core/features/workouts/domain/exercise_set.dart';
import 'package:cat_calories_core/features/workouts/domain/workout_place.dart';
import 'package:test/test.dart';

void main() {
  final created = DateTime(2026, 11, 1, 10);
  final now = DateTime(2026, 11, 29, 20);

  WorkoutPlace place(String id, {String profile = 'p1'}) => WorkoutPlace(
      id: id,
      profileId: profile,
      name: 'Gym $id',
      createdAt: created,
      updatedAt: created);

  Exercise exercise(String id,
          {String profile = 'p1', String? name, DateTime? deletedAt}) =>
      Exercise(
          id: id,
          profileId: profile,
          name: name ?? id,
          createdAt: created,
          updatedAt: created,
          deletedAt: deletedAt);

  ExerciseEntry entry(String id, String exerciseId,
          {String profile = 'p1',
          DateTime? updatedAt,
          DateTime? deletedAt,
          List<ExerciseSet> sets = const []}) =>
      ExerciseEntry(
          id: id,
          profileId: profile,
          exerciseId: exerciseId,
          placeId: 'gym',
          equipmentId: 'press',
          performedAt: DateTime(2026, 11, 20, 18, 30),
          note: 'felt good',
          sets: sets,
          createdAt: created,
          updatedAt: updatedAt ?? created,
          deletedAt: deletedAt);

  final press = Equipment(
      id: 'press',
      profileId: 'p1',
      placeId: 'gym',
      name: 'Leg press',
      weightUnit: WeightUnit.lb,
      createdAt: created,
      updatedAt: created);

  WorkoutRecords diary() => WorkoutRecords(
        places: [place('gym'), place('other', profile: 'p2')],
        equipment: [press],
        exercises: [
          exercise('squat'),
          exercise('old', deletedAt: created),
          exercise('gone', deletedAt: created),
        ],
        entries: [
          entry('e1', 'squat', sets: [
            const ExerciseSet(
                side: SetSide.left,
                reps: 12,
                weight: 32.5,
                weightUnit: WeightUnit.kg,
                rirMin: 1,
                rirMax: 2,
                parts: [8, 3],
                extra: {'tempo': '3-1-1'}),
            const ExerciseSet(),
          ]),
          entry('e2', 'old'),
          entry('e3', 'squat', deletedAt: created),
        ],
      );

  String workoutsFile(Map<String, Object?> arrays, {String? profileId}) =>
      jsonEncode({
        'format': 'cat_calories.workouts',
        'version': 1,
        if (profileId != null) 'profile_id': profileId,
        ...arrays,
      });

  String metricsFile(Map<String, Object?> arrays, {String? profileId}) =>
      jsonEncode({
        'format': 'cat_calories.metrics',
        'version': 1,
        if (profileId != null) 'profile_id': profileId,
        ...arrays,
      });

  List<String> errorsOf(void Function() parse) {
    try {
      parse();
    } on TransferFileException catch (e) {
      return [for (final error in e.errors) error.toString()];
    }
    fail('expected a TransferFileException');
  }

  WorkoutRecords parseWorkouts(String text,
          {String profileId = 'p1',
          WorkoutRecords stored = const WorkoutRecords()}) =>
      parseWorkoutsFile(text, profileId: profileId, stored: stored, now: now);

  group('export', () {
    test('leaves out deleted entries and other profiles', () {
      final file =
          jsonDecode(buildWorkoutsFile(diary(), profileId: 'p1', now: now))
              as Map<String, dynamic>;

      expect(file['format'], 'cat_calories.workouts');
      expect(file['version'], 1);
      expect(file['profile_id'], 'p1');
      expect([for (final e in file['entries']) e['id']], ['e1', 'e2']);
      expect([for (final p in file['places']) p['id']], ['gym']);
      expect(file.containsKey('day_metrics'), isFalse);
    });

    test('keeps a deleted exercise an entry points at', () {
      final file =
          jsonDecode(buildWorkoutsFile(diary(), profileId: 'p1', now: now))
              as Map<String, dynamic>;
      final exercises = {for (final e in file['exercises']) e['id']: e};

      expect(exercises.keys, unorderedEquals(['squat', 'old']));
      expect(exercises['old']['deleted_at'], created.millisecondsSinceEpoch);
    });

    test('round trip keeps every field and unknown set keys', () {
      final stored = diary();
      final text = buildWorkoutsFile(stored, profileId: 'p1', now: now);

      final parsed = parseWorkouts(text);

      final original = stored.entries.first.toJson();
      expect(parsed.entries.first.toJson(), original);
      expect(parsed.entries.first.sets.first.extra, {'tempo': '3-1-1'});
      expect(parsed.equipment.single.toJson(), press.toJson());
    });

    test('metrics leave out deleted values', () {
      final steps = DayMetricEntry.manual(
          profileId: 'p1',
          metric: DayMetric.steps,
          day: DateTime(2026, 11, 20),
          value: 9000,
          note: null,
          now: created);
      final file = jsonDecode(buildMetricsFile(
          MetricRecords(dayMetrics: [
            steps,
            DayMetricEntry.manual(
                    profileId: 'p1',
                    metric: DayMetric.steps,
                    day: DateTime(2026, 11, 21),
                    value: 1,
                    note: null,
                    now: created)
                .markedDeleted(created),
          ]),
          profileId: 'p1',
          now: now)) as Map<String, dynamic>;

      expect(file['format'], 'cat_calories.metrics');
      expect([for (final m in file['day_metrics']) m['day']], ['2026-11-20']);
    });
  });

  group('header', () {
    test('a file of the other scope is rejected', () {
      final errors = errorsOf(() => parseWorkouts(metricsFile({})));

      expect(errors.single, contains('Expected a Workouts file'));
      expect(errors.single, contains('found a Metrics file'));
    });

    test('a newer version asks to update the app', () {
      final text =
          jsonEncode({'format': 'cat_calories.workouts', 'version': 2});

      expect(errorsOf(() => parseWorkouts(text)).single,
          contains('update the app'));
    });

    test('text that is not JSON is rejected', () {
      expect(errorsOf(() => parseWorkouts('L 12x32.5kg')).single,
          contains('Not a JSON file'));
    });
  });

  group('hand-made files', () {
    test('ISO time without created_at and updated_at', () {
      final parsed = parseWorkouts(workoutsFile({
        'exercises': [
          {'id': 'bench', 'name': 'Bench press'},
        ],
        'entries': [
          {
            'id': 'e-2026-03-14-1',
            'exercise_id': 'bench',
            'performed_at': '2026-03-14T18:30',
            'sets': [
              {'reps': 10, 'weight': 20, 'implements': 2, 'side': 'left'},
              {},
            ],
          },
        ],
      }));

      final stored = parsed.entries.single;
      expect(stored.performedAt, DateTime(2026, 3, 14, 18, 30));
      expect(stored.createdAt, DateTime(2026, 3, 14, 18, 30));
      expect(stored.updatedAt, now);
      expect(stored.profileId, 'p1');
      expect(stored.status, EntryStatus.done);
      expect(stored.sets.first.totalWeightKg, isNull);
      expect(stored.sets.first.weight, 20);
      expect(stored.sets.last.isBlank, isTrue);
      expect(parsed.exercises.single.createdAt, now);
    });

    test('an ISO time with an offset keeps its instant', () {
      expect(parseTransferTime('2026-03-14T15:30:00Z'),
          DateTime.utc(2026, 3, 14, 15, 30).toLocal());
      expect(parseTransferTime(1700000000123),
          DateTime.fromMillisecondsSinceEpoch(1700000000123));
      expect(() => parseTransferTime('yesterday'), throwsFormatException);
    });

    test('a measurement without id gets the derived one', () {
      final parsed = parseMetricsFile(
          metricsFile({
            'body_measurements': [
              {'kind': 'waist', 'day': '2026-03-14', 'value': 91},
              {
                'kind': 'upper_arm',
                'side': 'left',
                'day': '2026-03-14',
                'value': 31.856
              },
            ],
            'day_metrics': [
              {'metric_key': 'steps', 'day': '2026-03-14', 'value': 12000},
            ],
          }),
          profileId: 'p1',
          now: now);

      final waist = parsed.bodyMeasurements.first;
      expect(
          waist.id,
          bodyMeasurementId(
              profileId: 'p1',
              kindKey: 'waist',
              side: null,
              day: '2026-03-14'));
      expect(parsed.bodyMeasurements.last.value, 31.86);
      expect(parsed.dayMetrics.single.source, manualMetricSource);
      expect(
          parsed.dayMetrics.single.id,
          dayMetricEntryId(
              profileId: 'p1',
              metricKey: 'steps',
              day: '2026-03-14',
              source: manualMetricSource));
    });
  });

  group('validation', () {
    test('an unknown exercise rejects the whole file', () {
      final errors = errorsOf(() => parseWorkouts(workoutsFile({
            'exercises': [
              {'id': 'squat', 'name': 'Squat'},
            ],
            'entries': [
              {'id': 'e1', 'exercise_id': 'squat', 'performed_at': 1},
              {'id': 'e2', 'exercise_id': 'bench', 'performed_at': 1},
            ],
          })));

      expect(errors.single, contains('entries[1] (id e2)'));
      expect(errors.single, contains('"bench"'));
    });

    test('every error is listed', () {
      final errors = errorsOf(() => parseWorkouts(workoutsFile({
            'exercises': [
              {'id': 'squat', 'name': 'Squat'},
              {'id': 'squat', 'name': 'Squat again'},
              {
                'id': 'curl',
                'name': 'Curl',
                'muscles': [
                  {'muscle': 'bicepz'},
                ]
              },
            ],
            'entries': [
              {
                'id': 'e1',
                'exercise_id': 'squat',
                'performed_at': 'soon',
                'sets': [
                  {
                    'reps': '12',
                    'side': 'up',
                    'parts': [8, 'x']
                  },
                ],
              },
            ],
          })));

      expect(errors, [
        contains('repeats'),
        contains('"bicepz"'),
        contains('performed_at'),
        contains('sets[0]: reps must be a whole number'),
        contains('side "up"'),
        contains('parts must be'),
      ]);
    });

    test('a reference may name a stored record of the profile', () {
      final parsed = parseWorkouts(
          workoutsFile({
            'entries': [
              {'id': 'e9', 'exercise_id': 'squat', 'performed_at': 1},
            ],
          }),
          stored: diary());

      expect(parsed.entries.single.exerciseId, 'squat');
    });

    test('an id of another profile on this phone is rejected', () {
      final errors = errorsOf(() => parseWorkouts(
          workoutsFile({
            'places': [
              {'id': 'other', 'name': 'Home'},
            ],
          }),
          stored: diary()));

      expect(errors.single, contains('used by another profile'));
    });

    test('metrics with bad kinds, sides, days and values', () {
      final errors = errorsOf(() => parseMetricsFile(
          metricsFile({
            'day_metrics': [
              {'metric_key': 'steps', 'day': '2026-03-14', 'value': 10.5},
              {'metric_key': 'steps', 'day': '2026-12-01', 'value': 10},
              {'metric_key': 'stepz', 'day': '2026-02-30', 'value': 1},
            ],
            'body_measurements': [
              {'kind': 'waste', 'day': '2026-03-14', 'value': 91},
              {'kind': 'thigh', 'day': '2026-03-14', 'value': 55},
              {
                'kind': 'waist',
                'side': 'left',
                'day': '2026-03-14',
                'value': 91
              },
              {'kind': 'waist', 'day': '2026-03-14', 'value': 91},
              {'kind': 'waist', 'day': '2026-03-14', 'value': 90},
            ],
          }),
          profileId: 'p1',
          now: now));

      expect(errors, [
        contains('whole number'),
        contains('future day'),
        contains('"stepz"'),
        contains('"2026-02-30"'),
        contains('"waste"'),
        contains('side is required for thigh'),
        contains('waist has no side'),
        contains('body_measurements[4]: the same value is already given in '
            'body_measurements[3]'),
      ]);
    });
  });

  group('merge', () {
    final text = buildWorkoutsFile(diary(), profileId: 'p1', now: now);

    test('a first import adds everything', () {
      final plan =
          WorkoutsImportPlan(parseWorkouts(text), const WorkoutRecords());

      expect([for (final g in plan.groups) g.added.length], [1, 2, 1, 2]);
    });

    test('importing the same file twice changes nothing', () {
      final first = parseWorkouts(text);
      final plan =
          WorkoutsImportPlan(parseWorkouts(text, stored: first), first);

      expect(writesNothing(plan.groups), isTrue);
      expect(plan.entries.unchanged, 2);
    });

    test('an edit made after the export is kept', () {
      final edited = diary();
      final stored = WorkoutRecords(
        places: edited.places,
        equipment: edited.equipment,
        exercises: edited.exercises,
        entries: [
          entry('e1', 'squat', updatedAt: now),
          ...edited.entries.skip(1)
        ],
      );

      final plan =
          WorkoutsImportPlan(parseWorkouts(text, stored: stored), stored);

      expect(plan.entries.updated, isEmpty);
    });

    test('an entry deleted after the export stays deleted', () {
      final stored = WorkoutRecords(
        places: diary().places,
        equipment: [press],
        exercises: diary().exercises,
        entries: [entry('e1', 'squat', updatedAt: now, deletedAt: now)],
      );

      final plan =
          WorkoutsImportPlan(parseWorkouts(text, stored: stored), stored);

      expect(plan.entries.toWrite.map((e) => e.id), ['e2']);
    });

    test('a regenerated hand-made file replaces the first import', () {
      String handMade(int reps) => workoutsFile({
            'exercises': [
              {'id': 'bench', 'name': 'Bench'},
            ],
            'entries': [
              {
                'id': 'e1',
                'exercise_id': 'bench',
                'performed_at': '2026-03-14T18:30',
                'sets': [
                  {'reps': reps},
                ],
              },
            ],
          });
      final first = parseWorkoutsFile(handMade(10),
          profileId: 'p1', stored: const WorkoutRecords(), now: created);

      final plan =
          WorkoutsImportPlan(parseWorkouts(handMade(12), stored: first), first);

      expect(plan.entries.updated.single.sets.single.reps, 12);
      expect(plan.entries.added, isEmpty);
    });

    test('two exercises with one name stay two', () {
      final stored = WorkoutRecords(exercises: [exercise('a', name: 'Bench')]);

      final plan = WorkoutsImportPlan(
          parseWorkouts(
              workoutsFile({
                'exercises': [
                  {'id': 'b', 'name': 'Bench'},
                ],
              }),
              stored: stored),
          stored);

      expect(plan.exercises.added.single.id, 'b');
    });
  });

  group('profiles', () {
    test('a file of another profile gets new ids, mapped alike', () {
      final text = buildWorkoutsFile(diary(), profileId: 'p1', now: now);
      final stored = diary();

      final parsed = parseWorkouts(text, profileId: 'p2', stored: stored);
      final plan = WorkoutsImportPlan(parsed, stored);

      final e1 = parsed.entries.first;
      expect(e1.id, foreignWorkoutId('p2', 'e1'));
      expect(e1.profileId, 'p2');
      expect(e1.exerciseId, foreignWorkoutId('p2', 'squat'));
      expect(e1.equipmentId, foreignWorkoutId('p2', 'press'));
      expect(parsed.equipment.single.placeId, foreignWorkoutId('p2', 'gym'));
      expect([for (final g in plan.groups) g.updated.length], [0, 0, 0, 0]);

      final again = WorkoutRecords(
        places: [...stored.places, ...parsed.places],
        equipment: [...stored.equipment, ...parsed.equipment],
        exercises: [...stored.exercises, ...parsed.exercises],
        entries: [...stored.entries, ...parsed.entries],
      );
      final second = WorkoutsImportPlan(
          parseWorkouts(text, profileId: 'p2', stored: again), again);
      expect(writesNothing(second.groups), isTrue);
    });

    test('metrics of another profile replace an older value of the day', () {
      final older = DayMetricEntry.manual(
          profileId: 'p2',
          metric: DayMetric.steps,
          day: DateTime(2026, 3, 14),
          value: 500,
          note: null,
          now: created);
      final stored = MetricRecords(dayMetrics: [older]);

      final parsed = parseMetricsFile(
          metricsFile({
            'day_metrics': [
              {
                'id': 'whatever',
                'profile_id': 'p1',
                'metric_key': 'steps',
                'day': '2026-03-14',
                'value': 12000,
                'source': 'manual',
                'created_at': created.millisecondsSinceEpoch,
                'updated_at': now.millisecondsSinceEpoch,
              },
            ],
          }, profileId: 'p1'),
          profileId: 'p2',
          now: now);
      final plan = MetricsImportPlan(parsed, stored);

      expect(plan.dayMetrics.updated.single.id, older.id);
      expect(plan.dayMetrics.updated.single.value, 12000);
      expect(plan.dayMetrics.added, isEmpty);
    });
  });

  test('a day must be a real date', () {
    expect(isTransferDay('2026-03-14'), isTrue);
    expect(isTransferDay('2026-02-30'), isFalse);
    expect(isTransferDay('14.03.2026'), isFalse);
  });

  test('scopes name their formats', () {
    expect(TransferScope.fromFormat('cat_calories.metrics'),
        TransferScope.metrics);
  });

  test('every JSON example of docs/data-import-export.md imports', () {
    final doc = File('../../docs/data-import-export.md').readAsStringSync();
    final blocks = RegExp(r'```json\n(.*?)```', dotAll: true)
        .allMatches(doc)
        .map((match) => match.group(1)!)
        .toList();
    expect(blocks, hasLength(3));

    final workouts = parseWorkouts(blocks[1]);
    final metrics = parseMetricsFile(blocks[2], profileId: 'p1', now: now);

    expect(parseWorkouts(blocks[0]).entries, isEmpty);
    expect(workouts.entries.first.sets.first.rirMax, 2);
    expect(workouts.entries.last.sets, hasLength(4));
    expect(metrics.bodyMeasurements, hasLength(4));
  });
}
