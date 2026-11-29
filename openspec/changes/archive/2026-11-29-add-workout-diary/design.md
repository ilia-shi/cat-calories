## Context

The user logs workouts in Telegram, entering each set during the workout. Two samples
of that log (January–April 2026 across Gym+ Savanorių pr., Gym+ Žemaitės g., Gym+
Panevėžys and a Berlin gym; September–November 2026 mostly in Gym+ Savanorių pr.) are
the source for this design. The notation maps to fields as follows:

| Diary notation | Meaning | Field |
|---|---|---|
| `L`, `R`, `L+R` | side | `side` |
| `12x25kg` | reps × weight | `reps`, `weight`, `weightUnit` |
| `22x20+20kg`, `19x(5+5)kg` | two implements or two plates of 20 kg | `weight` 20, `implements` 2 |
| `#1-2`, `#0`, `#` | felt reps in reserve, a range; empty means not judged | `rirMin`, `rirMax` |
| `+2 min`, `+>=5 min`, `+2h` | rest | derived from `completedAt` |
| `6/5/4/3` | sets of reps only | one set each, `reps` only |
| `40s`, `9 этаж 01:07` | duration | `durationSeconds` |
| `5 min, resistance 21/25, 158 bpm, 0.22 km, 75 kcal` | cardio | one set: duration, level, heart rate, distance, kcal |
| `Lx2/Rx2 10/10` | 10 reps per side, alternating 2 left and 2 right | two sets, `chunk` 2 |
| `(rest-pause 10-20 sec, 20+20kg) 10/5/4/5` | one set with short pauses | `parts` [10, 5, 4, 5] |
| `black band`, `+ рюкзак ≈5кг`, `~30cm` | load that is not a plain weight | `loadNote` |
| `калибровочные подходы` | warm-up or calibration | `kind` warmup |
| `14x15?` | unit not written | `weightUnit` null |
| `pos 4/6`, `наклон 2/4` | machine setup | equipment `setupNote` |
| `(прижать спину, не напрягать)` | technique cue | exercise `techniqueNote` |
| `(Боль в левом плече)` | event | set `note` |
| `🚫 Занято / Лень, не учитывать`, `Сломался тренажер` | skipped | entry `status` skipped, `skipReason` |
| `сделал неправильно, не засчитывать` | done, not counted | entry `status` notCounted |
| `Херня, больше не делать`, `deprecated` | exercise retired | exercise `archivedAt` |
| `4 подхода до отказа`, no numbers | count only | 4 sets with `rirMax` 0 and nothing else |

`packages/core/lib/features/activity_tracking/` holds an earlier draft (`ActivityRecord`,
`Exercise`, `SetRecord`, `TrackingMetric`, `MetricValue`) that nothing imports. It has
no workout grouping, no place, a mutable `userId` instead of a profile, and a
`TrackingMetric.sets` value that `MetricValueFactory` rejects. Its notes in
`specs/check.md` are covered by the table above.

`DayMetric` (`packages/core/lib/features/metrics/`) is the precedent for a synced,
profile-scoped entity kept only in `sync_entries` on the server, with a soft delete.

## Goals / Non-Goals

**Goals:**
- Logging a set during a workout takes one tap when it repeats last time and a couple
  of taps when one number changes.
- Nothing is required beyond picking an exercise. A vague entry is a valid entry.
- Numbers from different machines with the same name are never compared by accident.
- The model holds everything in both diary samples, so a later import loses nothing.

**Non-Goals:**
- Place detection by GPS, and any location permission.
- Templates or programs, and planned-but-not-done exercises outside the skipped status.
- Charts, estimated 1RM, left/right comparison, muscle groups, weekly set counts.
- A rest timer with sound or notifications.
- Import of the Telegram history.
- Workouts in the calendar, the LLM export, the web client and server statistics.
- Health Connect exercise sessions.
- Body measurements (in `add-muscle-load`).

## Decisions

### The exercise entry is the record; the workout is derived

The user trains on impulse at home or outside, so starting and finishing a session is
an extra step, and the diary shows session headers are the least reliable part. An
`ExerciseEntry` is one exercise done once with its sets. A workout is computed when a
list is shown: entries sorted by `performedAt` belong to one workout while the gap
between the end of one entry (its last set's `completedAt`, else its `performedAt`) and
the start of the next is at most 60 minutes. The constant lives in core.

A workout's start is its first set's `completedAt` (else the first entry's
`performedAt`), its end the last set's `completedAt`. With fewer than two timestamps
its duration is unknown and shown as a dash. A workout belongs to the local calendar
day of its start, so 23:05–01:20 stays on the first day.

Alternative: a `Workout` entity that entries reference. Rejected: an extra action, a
state that can be left open, and one more synced entity. An optional manual group id
can be added later if the 60-minute rule proves wrong.

### Places and equipment, with coordinates as an optional attribute

The same name on different machines must not be compared. Raw coordinates on each
entry were considered and rejected as the primary key: indoor GPS is off by tens of
metres, two gyms of one chain can be close, the Berlin entries would have no fix, a
coordinate cannot say "this stack is in lbs" or "pos 4/6", and every entry would need
a location permission.

- `WorkoutPlace`: name, optional `latitude`/`longitude`, `archivedAt`. Coordinates are
  stored now so a later increment can pick the nearest place automatically. This
  change only lets the user pick a place; the last used place is pre-selected.
- `Equipment`: place, name, optional exercise it is usually used for, `weightUnit`
  (kg, lb or null), `setupNote` ("pos 4/6"), `loadNote` ("number = plates per side, bar
  not counted"; "black < blue < purple"), `archivedAt`. Two machines of one kind in one
  gym ("Arm curl machine, the second one, worse") are two equipment rows.
- An entry has optional `placeId` and `equipmentId`. Progress (a later increment)
  compares entries with the same exercise and equipment, or the same exercise and
  place when no equipment is set.

### Every set field is optional

`ExerciseSet` fields: `completedAt`, `side` (left, right, both), `reps`, `weight`,
`weightUnit`, `implements`, `loadNote`, `durationSeconds`, `distanceMeters`, `level`
(text, "21/25"), `heartRate`, `kcal`, `rirMin`, `rirMax`, `kind` (working, warmup),
`chunk`, `parts`, `note`. All are nullable except `kind`, which defaults to working.
A set with no values is valid and shown as "set". "Add N sets" creates N empty sets
for entries like "4 sets to failure".

There is no per-exercise list of fields. The entry screen shows the fields the
previous entry of the exercise used, and the user can open the rest. This keeps the
catalog free of configuration forms.

### Weight is a number, a unit and a count of implements

`weight` is the number on one implement as written (one dumbbell, one plate side, one
stack). `implements` defaults to 1; `20+20kg` is weight 20, implements 2. The total is
`weight × implements`. `weightUnit` null means the unit was not known; such sets are
shown with "?" and excluded from cross-unit comparison. Conversion uses
1 lb = 0.45359237 kg and is only for display and later comparison; stored values stay
as entered. What the number means on a given machine (plates per side, bar not
counted) is the equipment's `loadNote`.

### Reps in reserve is an optional, felt range

The user rates it by feel and knows the feeling is often wrong. It is stored as
entered: `#1-2` is `rirMin` 1, `rirMax` 2, `#0` is both 0, `#` or nothing is null.
"To failure" is `rirMax` 0. Labels say "felt in reserve", not a measured value.

### Side, alternation and rest-pause

`L/R 10/10` is two sets. `Lx2/Rx2 10/10` is two sets with `chunk` 2, meaning reps were
alternated in groups of two. A rest-pause set keeps the total in `reps` and the
mini-sets in `parts`. After saving a left set the next set defaults to right with the
same values; after a right set that followed a left set it defaults to left.

### Pre-fill from the previous entry

When an exercise is opened, the previous entry is the latest done or not-counted entry
of the same exercise, preferring the same equipment, then the same place, then any.
New set number i is pre-filled from that entry's set i; past its last set, from the
set just saved. `completedAt` is never copied. The previous entry's sets are shown
above today's.

### Skipped and not counted

`status`: done (default), skipped, notCounted. `skipReason` is free text with
suggestions (busy, broken, no time). A skipped entry is listed greyed and ignored for
pre-fill; a not-counted entry keeps its numbers for reference and is shown struck
through. Later statistics ignore both.

### Storage and sync

Sets are stored inside the entry as JSON (`sets_json`), and an entry syncs as one
`exercise_entry` entity. Sets are always edited together on one screen by one user,
so last-writer-wins per entry is enough, and a separate `exercise_set` entity would
multiply sync entries for no gain. Unknown keys in a set map are kept on read and
written back, so an older app version does not drop fields added later.

Each entity carries `profileId`, `createdAt`, `updatedAt` and `deletedAt`. Deleting is
a soft delete because `Syncer` never pushes a deletion from the phone, like `DayMetric`.
Ids are random UUID v4: unlike day metrics, two entries of one exercise on one day are
legitimate.

Tables (migration `V021AddWorkouts`, also added to `V001InitialSchema`):
`workout_places`, `exercises`, `equipment`, `exercise_entries` with index
`(profile_id, exercise_id, performed_at)` for pre-fill and `(profile_id, performed_at)`
for the list.

### Feature placement

`lib/features/workouts/` and `packages/core/lib/features/workouts/`, a leaf feature.
`features/dashboard` imports it only for the menu entry. A new `workouts_isolation`
rule in `analysis_options.yaml` mirrors `metrics_isolation`.

### UI

- Menu entry "Workouts" opens `WorkoutsScreen`: derived workouts newest first, each
  with day, time range, place and its entries; a button adds an exercise.
- `ExercisePickerSheet`: search over the catalog, recent first; typing a name that does
  not exist offers "Create". Place and equipment chips sit on top, pre-selected from
  the last entry.
- `ExerciseEntryScreen`: previous entry, today's sets with time and rest, set editor
  (side toggle, steppers for reps and weight, RIR chips 0–4+ and "?", more fields),
  "+ set", "Add N sets", status menu, entry note. A small "since last set" counter shows
  elapsed time; no sound.
- Editing a past entry or set, including `completedAt`, uses the same screen.

## Risks / Trade-offs

- The 60-minute rule can split a workout with a long break or merge two close ones →
  the grouping is display-only and the constant can change without touching data.
- JSON sets cannot be queried in SQL → later statistics load entries per exercise,
  which the index keeps small for one user.
- Equipment rows can multiply → equipment is optional, and an entry without it still
  compares by place.
- A free-text `loadNote` for bands is not ordered → enough to store now; band order can
  become structured when progress needs it.

## Migration Plan

`V021AddWorkouts` creates four empty tables. No existing data changes. Rollback is
leaving the tables unused; the app version that does not know the entity types ignores
them during sync.

## Open Questions

- Bodyweight exercises (pull-ups, dips, push-ups) depend on body weight. Join with the
  body weight measurement from `add-muscle-load` in the progress increment, or record it
  on the entry?
- Should detection by GPS create places automatically, or only suggest known ones?
