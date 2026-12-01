## Why

Real use of the workout diary showed five problems. The `×1` / `×2` chips next to the
unit read like alternation, while they set the number of implements (`20+20 kg`). The
draft of the next set copies reps in reserve from the previous set, although they are
felt anew each time, so a stale value gets saved with one tap. The reps in reserve
chips end at `4+`, so exactly 4 cannot be recorded and nothing above it can be
told apart. The fields of the "Time, cardio, load, note" block are plain text fields
with floating labels and no gaps between rows, unlike the reps and weight fields
right above them. And a workout card on the Workouts screen packs day, time, duration
and place into one dotted line and lists its exercises oldest first without times.

## What Changes

- **Implements.** The chips get a label above them, `Implements`, and read `1` and
  `2` instead of `×1` and `×2`. Alternation stays where it is ("Alternate by" in the
  more fields block).
- **Reps in reserve are never pre-filled.** Neither from the previous entry of the
  exercise nor from the set just saved; the draft always starts at `?`.
- **Reps in reserve chips `0 1 2 3 4 5+`.** 4 becomes an exact value and a range end;
  `5+` has no upper bound. Stored `4+` values stay and are still shown as `RIR 4+`.
- **Form fields kit** in `lib/common/widgets/form/`: `LabeledField` (label always above
  a squircle text field), `NumberStepField` moved there and built on the same label,
  and `FieldGrid` (rows of one to three fields with a 12 px gap both ways). The set
  editor and the "Time, cardio, load, note" block use it. A test forbids `labelText`
  outside a shrinking list of files not yet moved, and `docs/ui-conventions.md`
  gains the rule.
- **Workout card.** Day on its own line; a clock icon before the time range and
  duration, a place icon before the places; entries newest first, each with its start
  time on the left.

Not part of this change: moving the other 19 files with `labelText` to the kit,
alternation chips, a migration of stored `4+` values.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `workouts`: implements labelling, reps in reserve values and pre-fill, and the
  workout card layout on the Workouts screen.

## Impact

- `packages/core/lib/features/workouts/domain/prefill.dart`: reps in reserve no longer
  copied. No data or JSON change.
- `lib/common/widgets/form/`: `LabeledField`, `NumberStepField` (moved from
  `lib/features/workouts/ui/entry/`), `FieldGrid`.
- `lib/features/workouts/ui/entry/`: `set_chip_rows.dart`, `set_editor.dart`,
  `set_more_fields.dart`; `lib/features/workouts/ui/muscles/` imports of
  `NumberStepField`.
- `lib/features/workouts/ui/workout_card.dart`.
- `test/common/labeled_field_guard_test.dart`, `docs/ui-conventions.md`,
  `skills/ui-conventions/SKILL.md`, `skills/review-ui/SKILL.md`.
- No migration, no sync or `api/openapi.yaml` change, no new dependency.
