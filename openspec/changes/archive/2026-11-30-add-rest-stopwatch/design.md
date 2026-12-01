## Context

`add-workout-diary` added `_SinceLastSet` in
`lib/features/workouts/ui/entry/draft_set_card.dart`: a `Timer.periodic` of 1 s that
shows `rest ${formatRest(elapsed)}` from the `completedAt` of the last set of the open
entry, hidden from 3 hours on. `ExerciseEntryCubit` loads only the entries of the same
exercise (`fetchByExercise`), so it does not know about sets of other exercises.

Core already has what the rule needs: `workoutGap` (60 minutes) in `workout.dart`,
which `groupWorkouts` uses to split entries (a gap larger than 60 minutes starts a new
workout), and `Workout.lastSetAt`.

## Goals / Non-Goals

**Goals:**
- The time since the last set of the workout is visible on the exercise screen of any
  exercise, including one with no sets yet, and on the Workouts screen.
- The stopwatch is visible exactly while a new set would still join the current
  workout.

**Non-Goals:**
- Countdown, target rest, sound, vibration, notifications, lock screen.
- Changing the `+3 min` rest between saved sets or the workout duration format.

## Decisions

### The start is the latest set time of the profile

The stopwatch starts at the latest `completedAt` over all live entries of the profile,
not over the current workout found by `groupWorkouts`. Both give the same time while
the workout is running, and the profile-wide maximum needs no grouping. A pure
function in core, `latestSetAt(Iterable<ExerciseEntry>)`, returns it or null when no
set has a time. Deleted entries are excluded because the repositories already return
live entries only.

On the exercise screen the start is the later of two times: the latest set time of the
other entries, loaded once in `ExerciseEntryCubit.load()` via `fetchByProfile` and
excluding the open entry's id, and the latest set time of the open entry's sets in the
current state. Adding, editing or deleting a set of the open entry moves the start at
once without a reload. Sets of other entries do not change while the screen is open.

Opening an old entry while a recent set exists shows the time since that recent set.
This is intended: the stopwatch answers "how long since my last set", whichever entry
is open.

### Visibility follows `workoutGap`

`restElapsed(lastSetAt, now)` in core returns the elapsed time, or null when there is
no set time, when the set time is later than `now`, or when the elapsed time is larger
than `workoutGap`. "Larger than" matches `groupWorkouts`: a set exactly 60 minutes
after the previous one still belongs to the same workout. The old 3-hour limit goes
away.

### Format `m:ss`, `h:mm:ss` from one hour on

`formatStopwatch(Duration)` in `set_format.dart`: `0:05`, `1:12`, `59:59`, `1:00:00`,
whole seconds rounded down. Because of the 60-minute limit the hour form appears only
at exactly 60 minutes, but the function covers it anyway. `formatRest` stays as it is
for `+3 min` and the workout duration.

### One widget for both screens

`RestStopwatch` in `lib/features/workouts/ui/rest_stopwatch.dart` takes `lastSetAt`
and owns the 1-second `Timer.periodic`, so only its text rebuilds every second. It
computes the elapsed time from `DateTime.now()` on every tick, so it stays right after
the app comes back from the background. It renders nothing when `restElapsed` is null.

- In `DraftSetCard` it replaces `_SinceLastSet` in the header row next to `Set N`, as
  `rest 1:12` in the secondary text colour, as before.
- On `WorkoutsScreen` it is a line above the list (`since last set 1:12`) inside the
  `ListView`, so it scrolls with the list, and it takes no space when hidden.
  `WorkoutsCubit` already reloads after the exercise screen closes, so the start
  is fresh when the user comes back.

Both screens are in the `workouts` feature, so no layering rule is touched.

## Risks / Trade-offs

- A set whose time was edited to the future hides the stopwatch until that time
  passes. → Acceptable; that rule is unchanged from `_SinceLastSet`.
- `fetchByProfile` on opening the exercise screen reads all entries of the profile.
  → The diary holds hundreds of entries, the read happens once per opening, and
  `WorkoutsCubit.load()` already does the same read.
- One timer per visible stopwatch, at most one per screen. → Negligible.
