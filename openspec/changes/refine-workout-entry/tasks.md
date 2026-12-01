## 1. Core

- [x] 1.1 Stop copying `rirMin` and `rirMax` in `prefillSet` (`packages/core/lib/features/workouts/domain/prefill.dart`), for both the previous entry and the set just saved
- [x] 1.2 Unit tests: draft after a set with `RIR 1–2` has none, draft from a previous entry with RIR has none, other fields still copied; `formatRir` for `RIR 4`, `RIR 5+` and a stored `RIR 4+`

## 2. Form fields kit

- [x] 2.1 Add `lib/common/widgets/form/field_label.dart` (`FieldLabel`) and `labeled_field.dart` (`LabeledField`: label above, squircle on `surfaceSubtle`, transparent borderless `TextField`)
- [x] 2.2 Move `NumberStepField`, `parseNumber` and `numberText` to `lib/common/widgets/form/number_step_field.dart`, build its label with `FieldLabel`, update imports in `set_editor.dart`, `set_more_fields.dart`, `body_measurement_sheet.dart`, `measurement_row.dart`
- [x] 2.3 Add `lib/common/widgets/form/field_grid.dart` (`FieldGrid`, rows of 1–3 fields, `gap` 12 both ways)
- [x] 2.4 Add `test/common/labeled_field_guard_test.dart`: `labelText:` only in the listed 19 files, and every listed file still uses it
- [x] 2.5 Widget test: `LabeledField` label sits above its field; `FieldGrid` rows are 12 apart

## 3. Set editor

- [x] 3.1 Split `WeightUnitChips`: unit chips, and an `Implements` group with `FieldLabel` above chips `1` and `2`
- [x] 3.2 `RirChips`: values `0 1 2 3 4 5+`, `5+` stores min 5 and no max, 4 works as a single value and a range end, a stored `4+` selects no chip
- [x] 3.3 Lay out reps and weight in `SetEditor` with `FieldGrid`; rebuild `SetMoreFields` as a `FieldGrid` of `LabeledField`s
- [x] 3.4 Widget tests: `Implements` label shown with `1` and `2`; after "+ Set" the draft shows `?` selected; picking 4 saves `RIR 4`, `5+` saves `RIR 5+`; every label in the open more fields block sits above its field; nothing overflows at 360 px

## 4. Workout card

- [x] 4.1 `WorkoutCard`: day line, meta row with `Icons.schedule` (time range · duration) and `Icons.place_outlined` (places, only when present), wrapping
- [x] 4.2 Entries newest first, each with `HH:mm` of `entry.start` in a leading column with tabular figures
- [x] 4.3 Widget tests: row entry at 16:38 listed before bench press at 16:00 with both times; no place icon without places; nothing overflows at 360 px

## 5. Docs for agents

- [x] 5.1 `docs/ui-conventions.md`: kit in the shared widget table and rule 6 (labels above fields via `LabeledField`/`NumberStepField`, spacing via `FieldGrid`, no new `labelText`)
- [x] 5.2 `skills/ui-conventions/SKILL.md` and `skills/review-ui/SKILL.md`: the same rule and a review check

## 6. Verification

- [x] 6.1 `flutter analyze` and `make arch`
- [x] 6.2 `dart test` in `packages/core` and `flutter test`
- [x] 6.3 `review-ui` on the changed widgets
- [x] 6.4 Check on a phone: add sets with RIR 4 and 5+, open the more fields block, read a workout card after a real workout

## 7. After the phone check

- [x] 7.1 `LabeledField.multiline` (starts 3 lines tall, Enter adds a line, grows with the text) for `Note` in `SetMoreFields`
- [x] 7.2 Workout card: places and set summaries wrap instead of ending in `…`; also the RIR label, the stopwatch and technique notes in the exercise picker
- [x] 7.3 Rule 7 in `docs/ui-conventions.md`, the `ui-conventions` and `review-ui` skills, and `test/common/no_truncation_guard_test.dart` with a shrinking list of files that still truncate
- [x] 7.4 Widget tests: a multiline field grows with new lines; a long place name wraps onto several lines
