import 'package:cat_calories_core/features/workouts/domain/exercise.dart';
import 'package:cat_calories_core/features/workouts/domain/exercise_entry.dart';
import 'package:cat_calories_core/features/workouts/domain/exercise_set.dart';
import 'package:cat_calories_core/features/workouts/domain/prefill.dart';
import 'package:cat_calories_core/features/workouts/domain/workout.dart';
import 'package:cat_calories_core/features/workouts/domain/workout_repository_interfaces.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

final class ExerciseEntryState {
  final ExerciseEntry entry;

  /// False until the first change; an entry opened and left empty is not kept.
  final bool isSaved;
  final ExerciseEntry? previous;

  /// The values the next set starts with.
  final ExerciseSet draft;

  /// Changes whenever [draft] is replaced from outside the editor, so the
  /// editor rebuilds its fields.
  final int draftVersion;
  final bool isDeleted;

  /// The latest set time of the profile's other entries.
  final DateTime? otherLastSetAt;

  const ExerciseEntryState({
    required this.entry,
    required this.isSaved,
    required this.previous,
    required this.draft,
    required this.draftVersion,
    this.isDeleted = false,
    this.otherLastSetAt,
  });

  /// Where the rest stopwatch starts: the latest set time of the profile,
  /// whichever entry it is in.
  DateTime? get lastSetAt {
    final own = latestSetAt([entry]);
    final other = otherLastSetAt;
    if (own == null || other == null) {
      return own ?? other;
    }

    return own.isAfter(other) ? own : other;
  }

  ExerciseEntryState copyWith({
    ExerciseEntry? entry,
    bool? isSaved,
    ExerciseSet? draft,
    bool nextDraft = false,
    bool? isDeleted,
  }) =>
      ExerciseEntryState(
        entry: entry ?? this.entry,
        isSaved: isSaved ?? this.isSaved,
        previous: previous,
        draft: draft ?? this.draft,
        draftVersion: nextDraft ? draftVersion + 1 : draftVersion,
        isDeleted: isDeleted ?? this.isDeleted,
        otherLastSetAt: otherLastSetAt,
      );
}

class ExerciseEntryCubit extends Cubit<ExerciseEntryState> {
  final ExerciseEntryRepositoryInterface _entries;
  final Exercise exercise;

  /// The unit of the entry's equipment, for a draft that has none.
  final WeightUnit? defaultUnit;
  final DateTime Function() _now;

  /// Whether anything was saved, so the list behind knows to reload.
  bool hasChanges = false;

  ExerciseEntryCubit(
    this._entries,
    this.exercise,
    ExerciseEntry entry, {
    required bool isSaved,
    this.defaultUnit,
    DateTime Function()? now,
  })  : _now = now ?? DateTime.now,
        super(ExerciseEntryState(
          entry: entry,
          isSaved: isSaved,
          previous: null,
          draft: const ExerciseSet(),
          draftVersion: 0,
        ));

  DateTime now() => _now();

  Future<void> load() async {
    final entry = state.entry;
    final history =
        await _entries.fetchByExercise(entry.profileId, entry.exerciseId);
    final previous = previousEntryFor(
      entries: history,
      exerciseId: entry.exerciseId,
      placeId: entry.placeId,
      equipmentId: entry.equipmentId,
      currentEntryId: entry.id,
      before: state.isSaved ? entry.start : null,
    );
    final all = await _entries.fetchByProfile(entry.profileId);

    emit(ExerciseEntryState(
      entry: entry,
      isSaved: state.isSaved,
      previous: previous,
      draft: _prefill(previous, entry.sets),
      draftVersion: state.draftVersion + 1,
      otherLastSetAt: latestSetAt(all.where((other) => other.id != entry.id)),
    ));
  }

  void updateDraft(ExerciseSet draft) {
    emit(state.copyWith(draft: draft));
  }

  Future<void> addSet() async {
    final now = _now();
    final set = state.draft.copyWith(completedAt: now);
    final sets = [...state.entry.sets, set];
    final first = state.entry.sets.isEmpty;

    await _save(
      state.entry.copyWith(
        sets: sets,
        performedAt: first ? now : null,
        now: now,
      ),
      draft: _prefill(state.previous, sets),
    );
  }

  /// Adds [count] sets without values, as in "4 sets to failure".
  Future<void> addBlankSets(int count, {required bool toFailure}) async {
    final now = _now();
    final blank = toFailure
        ? ExerciseSet(completedAt: now, rirMin: 0, rirMax: 0)
        : ExerciseSet(completedAt: now);
    final sets = [...state.entry.sets, for (var i = 0; i < count; i++) blank];

    await _save(state.entry.copyWith(sets: sets, now: now));
  }

  Future<void> replaceSet(int index, ExerciseSet set) async {
    final sets = [...state.entry.sets]..[index] = set;

    await _save(state.entry.copyWith(sets: sets, now: _now()));
  }

  Future<void> removeSet(int index) async {
    final sets = [...state.entry.sets]..removeAt(index);

    await _save(state.entry.copyWith(sets: sets, now: _now()),
        draft: _prefill(state.previous, sets));
  }

  Future<void> setStatus(EntryStatus status, String? skipReason) async {
    await _save(state.entry.copyWith(
      status: status,
      skipReason: status == EntryStatus.skipped ? skipReason : null,
      now: _now(),
    ));
  }

  Future<void> setNote(String? note) async {
    await _save(state.entry.copyWith(note: note, now: _now()));
  }

  Future<void> setPerformedAt(DateTime performedAt) async {
    await _save(state.entry.copyWith(performedAt: performedAt, now: _now()));
  }

  Future<void> delete() async {
    if (state.isSaved) {
      await _entries.delete(state.entry);
      hasChanges = true;
    }
    emit(state.copyWith(isDeleted: true));
  }

  ExerciseSet _prefill(ExerciseEntry? previous, List<ExerciseSet> sets) {
    final set = prefillSet(previous: previous, currentSets: sets);
    if (set.weightUnit != null || defaultUnit == null) {
      return set;
    }

    return set.copyWith(weightUnit: defaultUnit);
  }

  Future<void> _save(ExerciseEntry entry, {ExerciseSet? draft}) async {
    await _entries.save(entry);
    hasChanges = true;
    emit(state.copyWith(
      entry: entry,
      isSaved: true,
      draft: draft,
      nextDraft: draft != null,
    ));
  }
}
