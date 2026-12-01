import 'package:cat_calories_core/features/workouts/domain/exercise_entry.dart';
import 'package:cat_calories_core/features/workouts/domain/exercise_set.dart';

/// The entry to repeat when [exerciseId] is done again: the latest done or
/// not-counted entry of that exercise, preferring the same equipment, then the
/// same place, then any. [currentEntryId] is never its own previous entry.
ExerciseEntry? previousEntryFor({
  required Iterable<ExerciseEntry> entries,
  required String exerciseId,
  String? placeId,
  String? equipmentId,
  String? currentEntryId,
  DateTime? before,
}) {
  final candidates = entries
      .where((entry) =>
          entry.exerciseId == exerciseId &&
          entry.id != currentEntryId &&
          !entry.isDeleted &&
          entry.status != EntryStatus.skipped &&
          (before == null || entry.start.isBefore(before)))
      .toList()
    ..sort((a, b) => b.start.compareTo(a.start));

  if (equipmentId != null) {
    for (final entry in candidates) {
      if (entry.equipmentId == equipmentId) {
        return entry;
      }
    }
  }
  if (placeId != null) {
    for (final entry in candidates) {
      if (entry.placeId == placeId) {
        return entry;
      }
    }
  }

  return candidates.isEmpty ? null : candidates.first;
}

/// The values a new set starts with. Set number i comes from the previous
/// entry's set i, past its last set from the set just saved. After a left set
/// the next set is the same set on the right; after a right set that followed
/// a left one, the next set is on the left. Time, note and reps in reserve are
/// never copied: reps in reserve are felt anew for every set.
ExerciseSet prefillSet({
  required ExerciseEntry? previous,
  required List<ExerciseSet> currentSets,
}) {
  final index = currentSets.length;
  final last = currentSets.isEmpty ? null : currentSets.last;
  final beforeLast =
      currentSets.length < 2 ? null : currentSets[currentSets.length - 2];

  ExerciseSet base;
  if (last != null && last.side == SetSide.left) {
    base = last.copyWith(side: SetSide.right);
  } else {
    final previousSets = previous?.sets ?? const <ExerciseSet>[];
    base = index < previousSets.length
        ? previousSets[index]
        : (last ?? const ExerciseSet());
    if (last != null &&
        last.side == SetSide.right &&
        beforeLast?.side == SetSide.left) {
      base = base.copyWith(side: SetSide.left);
    }
  }

  return ExerciseSet(
    side: base.side,
    reps: base.reps,
    weight: base.weight,
    weightUnit: base.weightUnit,
    implements: base.implements,
    loadNote: base.loadNote,
    durationSeconds: base.durationSeconds,
    distanceMeters: base.distanceMeters,
    level: base.level,
    heartRate: base.heartRate,
    kcal: base.kcal,
    kind: base.kind,
    chunk: base.chunk,
    parts: base.parts,
  );
}
