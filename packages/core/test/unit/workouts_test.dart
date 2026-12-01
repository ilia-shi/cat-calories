import 'package:cat_calories_core/features/workouts/domain/equipment.dart';
import 'package:cat_calories_core/features/workouts/domain/exercise.dart';
import 'package:cat_calories_core/features/workouts/domain/exercise_entry.dart';
import 'package:cat_calories_core/features/workouts/domain/exercise_set.dart';
import 'package:cat_calories_core/features/workouts/domain/prefill.dart';
import 'package:cat_calories_core/features/workouts/domain/set_format.dart';
import 'package:cat_calories_core/features/workouts/domain/workout.dart';
import 'package:cat_calories_core/features/workouts/domain/workout_place.dart';
import 'package:cat_calories_core/features/workouts/sync/workout_sync_adapters.dart';
import 'package:test/test.dart';

void main() {
  final created = DateTime(2026, 11, 28, 16);

  ExerciseEntry entry({
    String id = 'e1',
    String exerciseId = 'x1',
    String? placeId,
    String? equipmentId,
    DateTime? performedAt,
    EntryStatus status = EntryStatus.done,
    List<ExerciseSet> sets = const [],
  }) =>
      ExerciseEntry(
        id: id,
        profileId: 'p1',
        exerciseId: exerciseId,
        placeId: placeId,
        equipmentId: equipmentId,
        performedAt: performedAt ?? created,
        status: status,
        sets: sets,
        createdAt: created,
        updatedAt: created,
      );

  ExerciseSet setAt(DateTime time, {int reps = 10}) =>
      ExerciseSet(completedAt: time, reps: reps);

  group('JSON', () {
    test('a set keeps keys of a newer version on a round trip', () {
      final json = {'reps': 12, 'tempo': '3-1-1', 'kind': 'working'};

      final back = ExerciseSet.fromJson(json).toJson();

      expect(back['tempo'], '3-1-1');
      expect(back['reps'], 12);
    });

    test('an empty set survives and reads as blank', () {
      final set = ExerciseSet.fromJson(const ExerciseSet().toJson());

      expect(set.isBlank, isTrue);
      expect(set.kind, SetKind.working);
    });

    test('an entry round trips through the sync adapter', () {
      final original = entry(
        placeId: 'g1',
        status: EntryStatus.skipped,
        sets: [
          ExerciseSet(
            completedAt: DateTime(2026, 11, 28, 16, 22),
            side: SetSide.left,
            reps: 9,
            weight: 32.5,
            weightUnit: WeightUnit.kg,
            implements: 2,
            rirMin: 1,
            rirMax: 2,
            parts: const [10, 5],
          ),
        ],
      );
      final adapter = exerciseEntrySyncAdapter();

      final back = adapter.fromSyncPayload(adapter.toSyncPayload(original));

      expect(adapter.entityType, 'exercise_entry');
      expect(adapter.extractScope(back), 'p1');
      expect(back.status, EntryStatus.skipped);
      expect(back.placeId, 'g1');
      expect(back.sets.single.toJson(), original.sets.single.toJson());
    });

    test('places, exercises and equipment round trip', () {
      final place = WorkoutPlace.create(
          profileId: 'p1', name: ' Gym+ Žemaitės ', now: created);
      final exercise =
          Exercise.create(profileId: 'p1', name: 'Face Pull', now: created);
      final equipment = Equipment.create(
              profileId: 'p1',
              placeId: place.id,
              name: 'Leg Extension',
              now: created)
          .edited(
              name: 'Leg Extension',
              weightUnit: WeightUnit.lb,
              setupNote: 'pos 1/7',
              loadNote: ' ',
              archived: false,
              now: created);

      expect(WorkoutPlace.fromJson(place.toJson()).name, 'Gym+ Žemaitės');
      expect(Exercise.fromJson(exercise.toJson()).name, 'Face Pull');
      final back = Equipment.fromJson(equipment.toJson());
      expect(back.weightUnit, WeightUnit.lb);
      expect(back.setupNote, 'pos 1/7');
      expect(back.loadNote, isNull);
    });
  });

  group('groupWorkouts', () {
    test('entries at most 60 minutes apart form one workout', () {
      final workouts = groupWorkouts([
        entry(id: 'a', sets: [
          setAt(DateTime(2026, 11, 28, 18, 40)),
          setAt(DateTime(2026, 11, 28, 18, 55))
        ]),
        entry(id: 'b', sets: [setAt(DateTime(2026, 11, 28, 19, 55))]),
      ]);

      expect(workouts, hasLength(1));
      expect(workouts.single.duration, const Duration(minutes: 75));
    });

    test('a gap over 60 minutes splits, newest first', () {
      final workouts = groupWorkouts([
        entry(id: 'a', sets: [setAt(DateTime(2026, 11, 28, 7, 15))]),
        entry(id: 'b', sets: [setAt(DateTime(2026, 11, 28, 8, 15, 1))]),
      ]);

      expect(workouts.map((w) => w.entries.single.id), ['b', 'a']);
    });

    test('a workout across midnight stays on its first day', () {
      final workouts = groupWorkouts([
        entry(id: 'a', sets: [setAt(DateTime(2026, 9, 26, 23, 5))]),
        entry(id: 'b', sets: [
          setAt(DateTime(2026, 9, 26, 23, 50)),
          setAt(DateTime(2026, 9, 27, 1, 20))
        ]),
      ]);

      expect(workouts, hasLength(1));
      expect(workouts.single.day, DateTime(2026, 9, 26));
    });

    test('fewer than two set times leave the duration unknown', () {
      final workouts = groupWorkouts([
        entry(sets: [setAt(DateTime(2026, 11, 28, 21))]),
      ]);

      expect(workouts.single.duration, isNull);
    });

    test('deleted entries are left out', () {
      final deleted = ExerciseEntry.fromJson(
          entry().toJson()..['deleted_at'] = created.millisecondsSinceEpoch);

      expect(groupWorkouts([deleted]), isEmpty);
    });
  });

  group('formatting', () {
    test('two implements and a felt range', () {
      const set = ExerciseSet(
        side: SetSide.both,
        reps: 22,
        weight: 20,
        weightUnit: WeightUnit.kg,
        implements: 2,
        rirMin: 1,
        rirMax: 2,
      );

      expect(formatSet(set), 'L+R 22 × 20+20 kg · RIR 1–2');
    });

    test('an unknown unit reads as a question mark', () {
      expect(formatSet(const ExerciseSet(weight: 15)), '15 ?');
    });

    test('a blank set reads as set', () {
      expect(formatSet(const ExerciseSet()), 'set');
    });

    test('cardio as one set', () {
      const set = ExerciseSet(
        durationSeconds: 300,
        level: '21/25',
        heartRate: 158,
        distanceMeters: 220,
        kcal: 75,
      );

      expect(
          formatSet(set), '5 min · level 21/25 · 158 bpm · 0.22 km · 75 kcal');
    });

    test('rest is rounded down to whole seconds', () {
      expect(
          formatRest(
              const Duration(minutes: 3, seconds: 30, milliseconds: 900)),
          '3 min 30 s');
    });

    test('pounds convert to kilograms', () {
      const set = ExerciseSet(weight: 100, weightUnit: WeightUnit.lb);

      expect(set.totalWeightKg, closeTo(45.359, 0.001));
      expect(const ExerciseSet(weight: 100).totalWeightKg, isNull);
    });
  });

  group('formatRir', () {
    test('exact four, five or more, and an old four or more', () {
      expect(formatRir(const ExerciseSet(rirMin: 4, rirMax: 4)), 'RIR 4');
      expect(formatRir(const ExerciseSet(rirMin: 3, rirMax: 4)), 'RIR 3–4');
      expect(formatRir(const ExerciseSet(rirMin: 5)), 'RIR 5+');
      expect(formatRir(const ExerciseSet(rirMin: 4)), 'RIR 4+');
    });
  });

  group('previousEntryFor', () {
    final gymA =
        entry(id: 'a', placeId: 'gA', performedAt: DateTime(2026, 11, 20));
    final gymB =
        entry(id: 'b', placeId: 'gB', performedAt: DateTime(2026, 11, 26));
    final skipped = entry(
        id: 's',
        placeId: 'gA',
        status: EntryStatus.skipped,
        performedAt: DateTime(2026, 11, 27));

    test('prefers the same place over a newer entry elsewhere', () {
      final previous = previousEntryFor(
          entries: [gymA, gymB, skipped], exerciseId: 'x1', placeId: 'gA');

      expect(previous?.id, 'a');
    });

    test('falls back to any place', () {
      final previous = previousEntryFor(
          entries: [gymA, gymB], exerciseId: 'x1', placeId: 'gC');

      expect(previous?.id, 'b');
    });

    test('prefers the same equipment', () {
      final onMachine = entry(
          id: 'm',
          placeId: 'gA',
          equipmentId: 'q1',
          performedAt: DateTime(2026, 11, 1));

      final previous = previousEntryFor(
          entries: [gymA, onMachine],
          exerciseId: 'x1',
          placeId: 'gA',
          equipmentId: 'q1');

      expect(previous?.id, 'm');
    });
  });

  group('prefillSet', () {
    final last = entry(sets: [
      ExerciseSet(
          completedAt: DateTime(2026, 11, 21, 16),
          side: SetSide.both,
          reps: 12,
          weight: 32.5,
          weightUnit: WeightUnit.kg,
          implements: 2,
          note: 'pain'),
      const ExerciseSet(side: SetSide.both, reps: 9),
    ]);

    test('set i comes from the previous entry without time or note', () {
      final set = prefillSet(previous: last, currentSets: const []);

      expect(formatSet(set), 'L+R 12 × 32.5+32.5 kg');
      expect(set.completedAt, isNull);
      expect(set.note, isNull);
    });

    test('past the previous sets the last saved set repeats', () {
      final set = prefillSet(previous: last, currentSets: const [
        ExerciseSet(reps: 1),
        ExerciseSet(reps: 2),
        ExerciseSet(reps: 7),
      ]);

      expect(set.reps, 7);
    });

    test('a left set is followed by the same set on the right', () {
      final set = prefillSet(previous: last, currentSets: const [
        ExerciseSet(side: SetSide.left, reps: 9, weight: 25),
      ]);

      expect(set.side, SetSide.right);
      expect(set.reps, 9);
      expect(set.weight, 25);
    });

    test('a right set after a left set is followed by a left set', () {
      final set = prefillSet(previous: null, currentSets: const [
        ExerciseSet(side: SetSide.left, reps: 9),
        ExerciseSet(side: SetSide.right, reps: 9),
      ]);

      expect(set.side, SetSide.left);
    });

    test('reps in reserve are never copied', () {
      final withRir = entry(sets: const [
        ExerciseSet(reps: 12, weight: 20, rirMin: 1, rirMax: 2),
      ]);

      final fromPrevious = prefillSet(previous: withRir, currentSets: const []);
      final afterSaved = prefillSet(previous: null, currentSets: const [
        ExerciseSet(reps: 10, weight: 25, rirMin: 1, rirMax: 2),
      ]);
      final afterLeft = prefillSet(previous: null, currentSets: const [
        ExerciseSet(side: SetSide.left, reps: 9, rirMin: 0, rirMax: 0),
      ]);

      expect(fromPrevious.reps, 12);
      expect(afterSaved.weight, 25);
      expect(afterLeft.side, SetSide.right);
      for (final set in [fromPrevious, afterSaved, afterLeft]) {
        expect(set.rirMin, isNull);
        expect(set.rirMax, isNull);
      }
    });

    test('nothing to copy gives an empty working set', () {
      final set = prefillSet(previous: null, currentSets: const []);

      expect(set.isBlank, isTrue);
    });
  });

  group('rest stopwatch', () {
    final last = DateTime(2026, 11, 28, 16, 6);

    test('starts at the latest set time across entries', () {
      final entries = [
        entry(id: 'a', sets: [setAt(DateTime(2026, 11, 28, 16)), setAt(last)]),
        entry(id: 'b', sets: [setAt(DateTime(2026, 11, 28, 16, 3))]),
        entry(id: 'c', sets: const [ExerciseSet(reps: 8)]),
      ];

      expect(latestSetAt(entries), last);
      expect(latestSetAt([entries.last]), isNull);
      expect(latestSetAt(const []), isNull);
    });

    test('is shown up to the workout gap and hidden after it', () {
      expect(restElapsed(last, last.add(const Duration(seconds: 72))),
          const Duration(seconds: 72));
      expect(restElapsed(last, last.add(workoutGap)), workoutGap);
      expect(
          restElapsed(
              last, last.add(workoutGap + const Duration(seconds: 1))),
          isNull);
    });

    test('is hidden without a set time or for a time in the future', () {
      expect(restElapsed(null, last), isNull);
      expect(restElapsed(last, last.subtract(const Duration(hours: 1))),
          isNull);
    });

    test('formats as minutes and seconds, hours from one hour on', () {
      expect(formatStopwatch(Duration.zero), '0:00');
      expect(formatStopwatch(const Duration(seconds: 5)), '0:05');
      expect(formatStopwatch(const Duration(seconds: 72, milliseconds: 900)),
          '1:12');
      expect(formatStopwatch(const Duration(minutes: 59, seconds: 59)),
          '59:59');
      expect(formatStopwatch(const Duration(hours: 1)), '1:00:00');
      expect(formatStopwatch(const Duration(hours: 1, minutes: 2, seconds: 5)),
          '1:02:05');
    });
  });
}
