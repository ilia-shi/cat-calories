## Context

The set editor (`SetEditor` in `lib/features/workouts/ui/entry/set_editor.dart`) shows,
from top to bottom: side chips, `NumberStepField`s for reps and weight (label above, in
a squircle on `surfaceSubtle`), `WeightUnitChips` (`kg lb ?` then `×1 ×2`, the latter
setting `ExerciseSet.implements`), `RirChips` (`0 1 2 3 4+ ?`, top value
`_rirTop = 4` stored as `rirMin` 4 and `rirMax` null), and a button that opens
`SetMoreFields`. `SetMoreFields` stacks plain `TextField`s with `labelText` in a
`Column` with no vertical gaps.

`prefillSet` in `packages/core/lib/features/workouts/domain/prefill.dart` builds the
draft from set i of the previous entry, or from the set just saved, and copies
`rirMin` and `rirMax` with the rest.

`WorkoutCard` builds one title line `Sat 28 Nov · 16:00–16:45 · 45 min · Gym` and lists
`workout.entries` in their stored order, oldest first, as `ListTile`s without times.

`labelText` is used in 20 files under `lib/`, one of them `set_more_fields.dart`.

## Goals / Non-Goals

**Goals:**
- Nothing on the set editor can be mistaken for alternation.
- Reps in reserve are always a fresh judgement.
- Every field of the set editor has its label above it and the same gaps.
- A shared kit that new forms use, with a test that keeps new `labelText` out.
- A workout card readable at a glance, latest exercise first.

**Non-Goals:**
- Alternation chips; `chunk` stays in "Alternate by".
- Moving the other 19 `labelText` files.
- Changing stored reps in reserve.

## Decisions

### Implements: a label, not a new control

`WeightUnitChips` splits into the unit chips and an `Implements` group: a label in the
`LabeledField` label style above chips `1` and `2`. Words like "dumbbells" were
rejected because the same field holds two plates on a bar (`19x(5+5)kg`).

### Reps in reserve are not pre-filled

`prefillSet` stops copying `rirMin` and `rirMax`, for both sources. The rule lives in
core so any client gets it. Saving the draft unchanged gives a set with no reps in
reserve, shown as nothing, which is honest for an unjudged set.

### Chips `0 1 2 3 4 5+`

`_rirTop` becomes 5. Tapping `5+` stores `rirMin` 5 and `rirMax` null; 4 now behaves
like 0–3 (single value, range end). A stored `4+` (`rirMin` 4, `rirMax` null) matches
no chip, so the editor shows none selected; `formatRir` still prints `RIR 4+`. One tap
overwrites it. No migration: "4 or more" is what the user felt and stays true.

### Form fields kit in `lib/common/widgets/form/`

- `FieldLabel`: the label text, `labelMedium` in `textSecondary`, padded 4 left and
  4 below, one line with ellipsis. The single source of the label style.
- `LabeledField`: `FieldLabel` above a squircle (`AppCard.squircleBorder(radius: 12)`
  on `surfaceSubtle`) holding a `TextField` with a transparent fill and no borders,
  per `docs/ui-conventions.md`. Takes `label`, `controller`, `hint`, `keyboardType`,
  `onChanged`, `maxLines`.
- `NumberStepField`: moved from `lib/features/workouts/ui/entry/`, with
  `parseNumber`/`numberText`, and built on `FieldLabel`. Its callers update imports.
- `FieldGrid`: a `Column` of rows separated by 12; each row is a list of one to three
  widgets in `Expanded` separated by 12. `FieldGrid.gap` = 12 is the one spacing
  constant for forms.

`SetEditor` lays out reps and weight with `FieldGrid`; `SetMoreFields` becomes a
`FieldGrid` of `LabeledField`s: `Time · km · kcal`, `Level · bpm · Alternate by`,
`Load`, `Rest-pause parts`, `Note`, then the warm-up switch. The kit sits in `common`,
so any feature may use it without crossing a feature boundary.

### Guard test with a shrinking list

`test/common/labeled_field_guard_test.dart` scans `lib/` for `labelText:` and fails
for any file not in a list of the 19 files that still use it. Moving a file means
deleting its line from the list; the test also fails when a listed file no longer
uses `labelText`, so the list cannot go stale. Rule 6 in `docs/ui-conventions.md`
and the `ui-conventions` and `review-ui` skills tell agents to use the kit.

### Workout card

```
Sat 28 Nov
🕑 16:00–16:45 · 45 min    📍 Gym
16:38  Row
       L 12 × 20 kg / R 12 × 20 kg
16:00  Bench press
```

The day is `titleSmall`. A meta row shows `Icons.schedule` with the time range and
duration, and `Icons.place_outlined` with the places when there are any, in
`textSecondary`, wrapping on narrow screens. Entries are shown in reverse of
`workout.entries`, and each row has `HH:mm` of `entry.start` in a fixed-width leading
column with tabular figures. `Workout.entries` and `groupWorkouts` keep their order.

### After the phone check: textarea note, no truncation

`Note` becomes `LabeledField.multiline`: `TextInputType.multiline`, `minLines` 3,
`maxLines` null, so Enter adds a line and the field grows. A long place name ended in
`…`; text in the app is never cut off now, only wrapped (rule 7 in
`docs/ui-conventions.md`). `test/common/no_truncation_guard_test.dart` fails on
`TextOverflow.ellipsis`, `fade` or `clip` outside a list of the 19 files that still
use one; like the `labelText` guard, the list only shrinks.

## Risks / Trade-offs

- Moving `NumberStepField` touches the muscles screen imports. → Import changes only,
  covered by its existing tests.
- A set saved without touching RIR now has none, where before it inherited one. →
  Intended; that is the point of the change.
- The guard list must be edited when a file is moved. → The failure message names the
  list and the rule.
