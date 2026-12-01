## Why

The exercise screen shows the time since the last set (`rest 1 min 12 s` in the next
set's card), but only for sets of the open entry. When the user finishes an exercise
and opens the next one, the new entry has no sets, so the counter is gone exactly when
the rest between exercises matters, and the Workouts screen, where the next exercise is
picked, shows no counter at all.

## What Changes

- **One stopwatch for the whole workout.** It counts up from the latest set time of
  the profile, across all entries, not only the open one. The first set of a new
  exercise shows the time since the last set of the previous exercise.
- **Visible on the Workouts screen** above the list, so the time keeps running while
  the user picks the next exercise.
- **Format `1:12`.** Minutes and seconds, `1:00:00` from one hour on. The rest shown
  between saved sets (`+3 min`) and the workout duration keep their format.
- **Hidden after 60 minutes**, using `workoutGap`, the same constant that splits
  entries into workouts, so the stopwatch is visible exactly while the workout can
  still continue. It also stays hidden when the latest set time is in the future.

Not part of this change: a countdown, target rest, sound, vibration, and an Android
notification or lock screen counter.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `workouts`: a new requirement for the live time since the last set on the exercise
  screen and the Workouts screen.

## Impact

- `packages/core/lib/features/workouts/domain/`: latest set time over entries, the
  visibility rule and the `1:12` format. No Flutter imports.
- `lib/features/workouts/ui/`: a shared `RestStopwatch` widget replacing
  `_SinceLastSet` in `entry/draft_set_card.dart`, the latest set time of other entries
  in `ExerciseEntryCubit`, and the stopwatch on `WorkoutsScreen`.
- No migration, no sync or `api/openapi.yaml` change, no new dependency or permission.
