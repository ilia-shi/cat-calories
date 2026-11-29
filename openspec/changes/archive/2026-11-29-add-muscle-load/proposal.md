## Why

The workout diary from `add-workout-diary` records what was done, but not which muscles
got how much load, and the user's occasional body measurements (waist, weight) live in
Telegram. The user wants one place showing the load of each muscle and the circumference
of the body part over it, per side, because the diary shows a steady left/right
difference.

This change requires `add-workout-diary` to be applied first.

## What Changes

- **Muscle groups.** A fixed list of 21 muscle groups lives in core. An exercise names
  its primary and secondary muscles (optional). Load per muscle is counted as working
  sets in a 7-day window: 1 for a primary muscle, 0.5 for a secondary one, counted
  separately for the left and right side.
- **Body measurements.** Body weight and circumferences (waist, hips, chest, shoulders,
  neck, upper arm, forearm, thigh, calf, the limbs per side), one value per kind, side
  and day, with decimals. Each circumference is linked to the muscles under it.
- **Muscles screen.** A schematic body, front and back, with each muscle coloured by
  its sets in the selected 7 days and each half of the body by its own side. Below it,
  a table of muscles with sets, left/right split, an 8-week trend and the linked
  measurement. A muscle opens weekly sets and the linked circumference on one time
  axis.
- New synced entity type `body_measurement`, kept by the server in the sync log only.
  The `exercise` payload gains its muscle list.

Later increments, not part of this change: personal set targets per muscle, a "hard
sets only" filter, body fat estimation, progress photos, measurements in the calendar
and the LLM export.

## Capabilities

### New Capabilities

- `muscle-load`: muscle groups of exercises, sets per muscle and side, and the Muscles
  screen with the body map, the muscle table and the muscle detail.
- `body-measurements`: recording body weight and circumferences and their link to
  muscle groups.

### Modified Capabilities

- `sync`: `body_measurement` joins the synced entity types and the profile scope, and
  the server keeps it in the sync log only.

## Impact

- `packages/core/lib/features/workouts/`: `MuscleGroup`, `ExerciseMuscle`, muscle load
  calculation, `BodyMeasurement`, `BodyMeasurementKind`, repository interface, sync
  adapter. No Flutter imports.
- `lib/features/workouts/`: measurement repository and sync repository, `MusclesCubit`,
  `MusclesScreen`, `MuscleDetailScreen`, `BodyMeasurementSheet`, `BodyMap`, tagging
  section on the exercise sheet.
- `assets/body_map/`: front and back body outlines as SVG path data from an MIT-licensed
  source, with its licence file kept next to it.
- New dependency `path_drawing` to turn SVG path data into Flutter `Path`s.
- `lib/database/migrations/v022_add_muscle_load.dart`, `v001_initial_schema.dart`,
  `migration_runner.dart`, `lib/common/service_registry.dart`,
  `lib/features/dashboard/ui/app_bar.dart`.
- No permission, no `api/openapi.yaml` change, no web UI.
