import 'package:cat_calories_core/features/workouts/domain/body_measurement.dart';
import 'package:cat_calories_core/features/workouts/domain/exercise.dart';
import 'package:cat_calories_core/features/workouts/domain/exercise_entry.dart';
import 'package:cat_calories_core/features/workouts/domain/exercise_set.dart';
import 'package:cat_calories_core/features/workouts/domain/muscle_group.dart';
import 'package:cat_calories_core/features/workouts/domain/muscle_load.dart';
import 'package:cat_calories_core/features/workouts/sync/workout_sync_adapters.dart';
import 'package:test/test.dart';

void main() {
  final created = DateTime(2026, 11, 1);
  final today = DateTime(2026, 11, 30, 21);

  Exercise exercise(String id, List<ExerciseMuscle> muscles) => Exercise(
        id: id,
        profileId: 'p1',
        name: id,
        muscles: muscles,
        createdAt: created,
        updatedAt: created,
      );

  final curl = exercise(
      'curl', [ExerciseMuscle.of(MuscleGroup.biceps, MuscleRole.primary)]);
  final pulldown = exercise('pulldown', [
    ExerciseMuscle.of(MuscleGroup.lats, MuscleRole.primary),
    ExerciseMuscle.of(MuscleGroup.biceps, MuscleRole.secondary),
  ]);
  final untagged = exercise('squat', const []);
  final exercises = {
    for (final item in [curl, pulldown, untagged]) item.id: item,
  };

  ExerciseEntry entry(
    String exerciseId,
    List<ExerciseSet> sets, {
    DateTime? at,
    EntryStatus status = EntryStatus.done,
  }) =>
      ExerciseEntry(
        id: '$exerciseId-${at ?? today}',
        profileId: 'p1',
        exerciseId: exerciseId,
        performedAt: at ?? DateTime(2026, 11, 30, 18),
        status: status,
        sets: sets,
        createdAt: created,
        updatedAt: created,
      );

  List<ExerciseSet> sets(SetSide side, int count) =>
      List.filled(count, ExerciseSet(side: side, reps: 10));

  MuscleLoad load(List<ExerciseEntry> entries, {DateTime? end}) => muscleLoad(
      entries: entries, exercises: exercises, windowEnd: end ?? today);

  group('muscleLoad', () {
    test('bilateral and unilateral sets', () {
      final result = load([
        entry('curl', [
          ...sets(SetSide.both, 3),
          ...sets(SetSide.left, 3),
          ...sets(SetSide.right, 3),
        ]),
      ]).of(MuscleGroup.biceps);

      expect((result.left, result.right, result.total), (6.0, 6.0, 6.0));
    });

    test('one side only', () {
      final result =
          load([entry('curl', sets(SetSide.left, 3))]).of(MuscleGroup.biceps);

      expect((result.left, result.right, result.total), (3.0, 0.0, 1.5));
      expect(result.isUneven, isTrue);
    });

    test('a secondary muscle gets half a set', () {
      final result = load([entry('pulldown', sets(SetSide.both, 4))]);

      expect(result.of(MuscleGroup.lats).total, 4);
      expect(result.of(MuscleGroup.biceps).left, 2);
      expect(result.of(MuscleGroup.biceps).right, 2);
    });

    test('warm-up sets and not-counted entries do not count', () {
      final result = load([
        entry('curl', [
          const ExerciseSet(kind: SetKind.warmup),
          ...sets(SetSide.both, 3),
        ]),
        entry('curl', sets(SetSide.both, 5),
            at: DateTime(2026, 11, 29), status: EntryStatus.notCounted),
      ]);

      expect(result.of(MuscleGroup.biceps).total, 3);
    });

    test('a set without a side or values counts for both sides', () {
      final result = load([
        entry('curl', const [ExerciseSet(), ExerciseSet()])
      ]);

      expect(result.of(MuscleGroup.biceps).total, 2);
    });

    test('the window is 7 days ending on the selected day', () {
      final monday = DateTime(2026, 11, 30);
      final result = load([
        entry('curl', sets(SetSide.both, 2), at: DateTime(2026, 11, 26, 19)),
        entry('curl', sets(SetSide.both, 5), at: DateTime(2026, 11, 23, 23)),
      ], end: monday);

      expect(result.of(MuscleGroup.biceps).total, 2);
    });

    test('sets of untagged exercises are counted apart', () {
      final result = load([entry('squat', sets(SetSide.both, 2))]);

      expect(result.untaggedSets, 2);
      expect(result.muscles, isEmpty);
    });

    test('the trend has 8 windows, oldest first', () {
      final trend = muscleLoadTrend(
        entries: [
          entry('curl', sets(SetSide.both, 4), at: DateTime(2026, 10, 6)),
          entry('curl', sets(SetSide.both, 2)),
        ],
        exercises: exercises,
        windowEnd: today,
      );

      expect(trend, hasLength(8));
      expect(trend.first.of(MuscleGroup.biceps).total, 4);
      expect(trend.last.of(MuscleGroup.biceps).total, 2);
    });
  });

  test('colour bands', () {
    expect([0.0, 0.5, 5.5, 6.0, 9.5, 10.0, 20.0, 20.5].map(LoadBand.of), [
      LoadBand.none,
      LoadBand.low,
      LoadBand.low,
      LoadBand.light,
      LoadBand.light,
      LoadBand.target,
      LoadBand.target,
      LoadBand.high,
    ]);
  });

  test('an unknown muscle key survives a round trip and is ignored', () {
    final json = exercise('x', [
      ExerciseMuscle.of(MuscleGroup.biceps, MuscleRole.primary),
      const ExerciseMuscle('serratus', MuscleRole.secondary),
    ]).toJson();
    final back = exerciseSyncAdapter().fromSyncPayload(json);

    expect(back.toJson()['muscles'], json['muscles']);
    expect(back.muscles.last.muscle, isNull);
    expect(back.roleOf(MuscleGroup.biceps), MuscleRole.primary);
  });

  group('BodyMeasurement', () {
    BodyMeasurement measure(double value, DateTime day,
            {MeasurementSide? side = MeasurementSide.left, DateTime? now}) =>
        BodyMeasurement.create(
          profileId: 'p1',
          kind: BodyMeasurementKind.upperArm,
          side: side,
          day: day,
          value: value,
          now: now ?? day,
        );

    test('the id depends on profile, kind, side and day only', () {
      final first = measure(31.0, DateTime(2026, 11, 29, 8));
      final second = measure(31.4, DateTime(2026, 11, 29, 22));
      final right =
          measure(31.0, DateTime(2026, 11, 29), side: MeasurementSide.right);

      expect(second.id, first.id);
      expect(right.id, isNot(first.id));
    });

    test('values keep two decimals and round trip', () {
      final weight = BodyMeasurement.create(
        profileId: 'p1',
        kind: BodyMeasurementKind.bodyWeight,
        side: null,
        day: DateTime(2026, 1, 23),
        value: 75.854,
        note: ' ',
        now: DateTime(2026, 1, 23),
      );
      final back = bodyMeasurementSyncAdapter()
          .fromSyncPayload(bodyMeasurementSyncAdapter().toSyncPayload(weight));

      expect(back.value, 75.85);
      expect(back.note, isNull);
      expect(formatMeasurement(BodyMeasurementKind.bodyWeight, back.value),
          '75.85 kg');
    });

    test('rejects a future day and a value of 0 or below', () {
      final now = DateTime(2026, 11, 30, 12);

      expect(bodyMeasurementError(90, DateTime(2026, 12, 1), now), isNotNull);
      expect(bodyMeasurementError(0, DateTime(2026, 11, 30), now), isNotNull);
      expect(bodyMeasurementError(90.5, DateTime(2026, 11, 30), now), isNull);
    });

    test('links circumferences to muscles', () {
      expect(BodyMeasurementKind.linkedTo(MuscleGroup.hamstrings),
          BodyMeasurementKind.thigh);
      expect(BodyMeasurementKind.linkedTo(MuscleGroup.biceps),
          BodyMeasurementKind.upperArm);
      expect(BodyMeasurementKind.bodyWeight.muscles, isEmpty);
    });

    test('change over the period compares with the value before it', () {
      final trend = measurementTrend(
        measurements: [
          measure(30.5, DateTime(2026, 9, 1)),
          measure(31.0, DateTime(2026, 10, 5)),
          measure(31.8, DateTime(2026, 11, 29)),
        ],
        kind: BodyMeasurementKind.upperArm,
        side: MeasurementSide.left,
        since: DateTime(2026, 10, 6),
        until: today,
      )!;

      expect(trend.latest.value, 31.8);
      expect(formatMeasurementChange(trend.change!), '+0.8');
    });

    test('a single value has no change', () {
      final trend = measurementTrend(
        measurements: [measure(31.8, DateTime(2026, 11, 29))],
        kind: BodyMeasurementKind.upperArm,
        side: MeasurementSide.left,
        since: DateTime(2026, 10, 6),
        until: today,
      )!;

      expect(trend.change, isNull);
    });
  });
}
