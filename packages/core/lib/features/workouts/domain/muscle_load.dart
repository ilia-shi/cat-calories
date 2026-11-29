import 'package:cat_calories_core/features/calorie_tracking/domain/record_day.dart';
import 'package:cat_calories_core/features/workouts/domain/exercise.dart';
import 'package:cat_calories_core/features/workouts/domain/exercise_entry.dart';
import 'package:cat_calories_core/features/workouts/domain/exercise_set.dart';
import 'package:cat_calories_core/features/workouts/domain/muscle_group.dart';

const int loadWindowDays = 7;
const int loadTrendWindows = 8;

/// Fractional sets one muscle got on each side.
final class SideLoad {
  final double left;
  final double right;

  const SideLoad(this.left, this.right);

  static const zero = SideLoad(0, 0);

  /// The mean of both sides, rounded to the nearest 0.5.
  double get total => ((left + right) / 2 * 2).round() / 2;

  /// True when the sides differ by one set or more.
  bool get isUneven => (left - right).abs() >= 1;

  SideLoad operator +(SideLoad other) =>
      SideLoad(left + other.left, right + other.right);
}

/// Load per muscle for one window, and sets of exercises with no known muscle.
final class MuscleLoad {
  final Map<MuscleGroup, SideLoad> muscles;
  final int untaggedSets;

  const MuscleLoad(this.muscles, this.untaggedSets);

  SideLoad of(MuscleGroup muscle) => muscles[muscle] ?? SideLoad.zero;
}

/// Colour bands for a number of sets, a guide rather than a target.
enum LoadBand {
  none,
  low,
  light,
  target,
  high;

  /// 0 none; above 0 and below 6 low; 6 to below 10 light; 10 to 20 target;
  /// above 20 high.
  static LoadBand of(double sets) {
    if (sets <= 0) {
      return none;
    }
    if (sets < 6) {
      return low;
    }
    if (sets < 10) {
      return light;
    }

    return sets <= 20 ? target : high;
  }
}

/// First day of the [loadWindowDays] window that ends on [windowEnd]'s day.
DateTime loadWindowStart(DateTime windowEnd) {
  final end = dayOf(windowEnd);

  return DateTime(end.year, end.month, end.day - (loadWindowDays - 1));
}

bool _inWindow(DateTime moment, DateTime windowEnd) {
  final day = dayOf(moment);

  return !day.isBefore(loadWindowStart(windowEnd)) &&
      !day.isAfter(dayOf(windowEnd));
}

/// Working sets of done entries whose start falls in the window ending on
/// [windowEnd]. A left set counts for the left side only, a right set for the
/// right only, and any other set for both.
MuscleLoad muscleLoad({
  required Iterable<ExerciseEntry> entries,
  required Map<String, Exercise> exercises,
  required DateTime windowEnd,
}) {
  final loads = <MuscleGroup, SideLoad>{};
  var untagged = 0;

  for (final entry in entries) {
    if (entry.isDeleted ||
        entry.status != EntryStatus.done ||
        !_inWindow(entry.start, windowEnd)) {
      continue;
    }
    final working =
        entry.sets.where((set) => set.kind == SetKind.working).toList();
    if (working.isEmpty) {
      continue;
    }

    final exercise = exercises[entry.exerciseId];
    if (exercise == null || !exercise.hasKnownMuscles) {
      untagged += working.length;
      continue;
    }

    for (final set in working) {
      final left = set.side != SetSide.right ? 1.0 : 0.0;
      final right = set.side != SetSide.left ? 1.0 : 0.0;
      for (final tagged in exercise.muscles) {
        final muscle = tagged.muscle;
        if (muscle == null) {
          continue;
        }
        final weight = tagged.role.weight;
        loads[muscle] = (loads[muscle] ?? SideLoad.zero) +
            SideLoad(left * weight, right * weight);
      }
    }
  }

  return MuscleLoad(loads, untagged);
}

/// The window ends of the last [loadTrendWindows] windows, oldest first, the
/// last one being [windowEnd]'s day.
List<DateTime> trendWindowEnds(DateTime windowEnd) {
  final end = dayOf(windowEnd);

  return [
    for (var i = loadTrendWindows - 1; i >= 0; i--)
      DateTime(end.year, end.month, end.day - i * loadWindowDays),
  ];
}

/// Load for each of the last [loadTrendWindows] windows, oldest first.
List<MuscleLoad> muscleLoadTrend({
  required Iterable<ExerciseEntry> entries,
  required Map<String, Exercise> exercises,
  required DateTime windowEnd,
}) =>
    [
      for (final end in trendWindowEnds(windowEnd))
        muscleLoad(entries: entries, exercises: exercises, windowEnd: end),
    ];
