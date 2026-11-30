import 'package:cat_calories_core/features/calorie_tracking/domain/record_day.dart';
import 'package:cat_calories_core/features/workouts/domain/exercise_entry.dart';

/// Entries further apart than this are two workouts.
const Duration workoutGap = Duration(minutes: 60);

/// A group of entries close in time. Derived for display, never stored.
final class Workout {
  /// Ordered by start, oldest first.
  final List<ExerciseEntry> entries;

  const Workout(this.entries);

  DateTime get start => entries.first.start;

  /// The local calendar day of [start], so 23:05–01:20 stays on the first day.
  DateTime get day => dayOf(start);

  /// Null when the workout has fewer than two set times.
  Duration? get duration {
    final times = [
      for (final entry in entries)
        for (final set in entry.sets)
          if (set.completedAt != null) set.completedAt!,
    ];
    if (times.length < 2) {
      return null;
    }
    times.sort();

    return times.last.difference(times.first);
  }

  /// The time of the last set, or null when no set has a time.
  DateTime? get lastSetAt => latestSetAt(entries);

  /// Place ids of the entries, in order of first appearance, without nulls.
  List<String> get placeIds {
    final ids = <String>[];
    for (final entry in entries) {
      final id = entry.placeId;
      if (id != null && !ids.contains(id)) {
        ids.add(id);
      }
    }

    return ids;
  }
}

/// Groups [entries] into workouts, newest first. An entry joins the workout
/// before it while its start is at most [workoutGap] after the latest end in
/// that workout. Deleted entries are left out.
List<Workout> groupWorkouts(Iterable<ExerciseEntry> entries) {
  final sorted = entries.where((entry) => !entry.isDeleted).toList()
    ..sort((a, b) => a.start.compareTo(b.start));

  final groups = <List<ExerciseEntry>>[];
  DateTime? groupEnd;
  for (final entry in sorted) {
    final end = groupEnd;
    if (end == null || entry.start.difference(end) > workoutGap) {
      groups.add([entry]);
      groupEnd = entry.end;
      continue;
    }

    groups.last.add(entry);
    if (entry.end.isAfter(end)) {
      groupEnd = entry.end;
    }
  }

  return [for (final group in groups.reversed) Workout(group)];
}

/// The latest set time over [entries], or null when no set has a time.
DateTime? latestSetAt(Iterable<ExerciseEntry> entries) {
  DateTime? last;
  for (final entry in entries) {
    for (final set in entry.sets) {
      final time = set.completedAt;
      if (time != null && (last == null || time.isAfter(last))) {
        last = time;
      }
    }
  }

  return last;
}

/// The time since [lastSetAt], or null while there is nothing to show: no set
/// time, a set time later than [now], or more than [workoutGap] passed, after
/// which a new set starts a new workout.
Duration? restElapsed(DateTime? lastSetAt, DateTime now) {
  if (lastSetAt == null) {
    return null;
  }

  final elapsed = now.difference(lastSetAt);
  if (elapsed.isNegative || elapsed > workoutGap) {
    return null;
  }

  return elapsed;
}
