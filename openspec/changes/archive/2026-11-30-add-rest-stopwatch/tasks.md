## 1. Core

- [x] 1.1 Add `latestSetAt(Iterable<ExerciseEntry>)` in `packages/core/lib/features/workouts/domain/workout.dart`: the latest `completedAt` over all sets, null when no set has a time
- [x] 1.2 Add `restElapsed(DateTime? lastSetAt, DateTime now)`: null for no time, a time later than `now`, or an elapsed time larger than `workoutGap`
- [x] 1.3 Add `formatStopwatch(Duration)` in `set_format.dart`: `0:05`, `1:12`, `59:59`, `1:00:00`, seconds rounded down
- [x] 1.4 Unit tests: latest time across entries and none, exactly 60 min shown and 60 min 1 s hidden, future time hidden, format cases

## 2. UI

- [x] 2.1 Add `RestStopwatch` in `lib/features/workouts/ui/rest_stopwatch.dart` (label, `lastSetAt`, 1-second timer, nothing when `restElapsed` is null)
- [x] 2.2 In `ExerciseEntryCubit.load()` read `fetchByProfile` and keep the latest set time of the other entries in the state; expose the start as the later of that time and the open entry's latest set time
- [x] 2.3 Replace `_SinceLastSet` in `entry/draft_set_card.dart` with `RestStopwatch` (`rest 1:12`), shown also for `Set 1`
- [x] 2.4 Show `RestStopwatch` (`since last set 1:12`) as the first item of the list on `WorkoutsScreen`, with the start from `latestSetAt` over the loaded entries
- [x] 2.5 Widget tests with a fixed clock: next exercise shows `rest 1:12`, Workouts screen shows `since last set 1:12`, saving a set restarts at `0:00`, hidden after 60 min, nothing overflows at 360 px

## 3. Verification

- [x] 3.1 `flutter analyze` and `make arch`
- [x] 3.2 `dart test` in `packages/core` and `flutter test`
- [x] 3.3 `review-ui` on the changed widgets
- [ ] 3.4 Check on a phone: two exercises in a row, the stopwatch on the next exercise and on the Workouts screen, and that it is gone an hour after the last set
