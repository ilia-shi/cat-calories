## Why

The workout diary and the body measurements of the last year live in Telegram messages.
The user will convert that log into a file by hand or with an LLM and needs a way to load
it into the app. Nothing in the app reads a file back: the only JSON export,
`CalorieExporter.exportToJson`, covers calorie records and has no import.

Sync between devices does not need this change: `workout_place`, `exercise`,
`equipment`, `exercise_entry` and `body_measurement` already sync through the server
and the synced folder since `add-workout-diary` and `add-muscle-load`. Imported records
reach other devices through that sync.

## What Changes

- **Two scopes, two files.** *Workouts* holds places, equipment, exercises and exercise
  entries with their sets. *Metrics* holds day metrics (steps, sleep and the rest of
  `DayMetric`) and body measurements. Each scope is exported and imported on its own.
- **One JSON file per scope** with a header (`format`, `version`, `exported_at`,
  `profile_id`) and one array per record type. Records use the same JSON as the sync
  payload, so unknown set keys survive. Deleted records are left out.
- **Import tolerant of hand-made files.** Times as milliseconds or ISO 8601,
  `created_at` and `updated_at` optional, `profile_id` of a record ignored, metric ids
  optional. The format is documented with an example in
  `docs/data-import-export.md`, so an LLM can convert the Telegram log.
- **Merge by id.** A record from the file is added when its id is new and replaces a
  stored record only when its `updated_at` is later. Import never deletes. Importing
  the same file twice changes nothing.
- **Any profile into the current one.** Records land in the current profile. Workout
  ids are re-derived when the file comes from another profile; metric ids are always
  derived from profile, kind and day, as they are on save.
- **Check before writing.** The whole file is validated first; any error rejects the
  import and lists the record and the reason. A valid file shows how many records are
  new, will be updated and are unchanged, and is written after confirmation.
- **Import / export screen** reached from the app menu, with an export and an import
  action per scope. Export opens the share sheet; import opens the file picker.

Not part of this change: the LLM markdown export of workouts (a separate change), CSV,
a parser of the Telegram notation, calorie records and products.

## Capabilities

### New Capabilities

- `data-import-export`: the workouts and metrics files, their validation, merge rules,
  profile handling and the Import / export screen.

### Modified Capabilities

None. Sync rules are unchanged; imported records are ordinary local records.

## Impact

- `packages/core/lib/features/data_transfer/domain/`: file header and scopes, time
  parsing, building and parsing both files, validation, id re-derivation, import plan.
  No Flutter imports.
- `lib/features/data_transfer/ui/`: `DataTransferScreen`, import preview sheet, cubit.
  It reads repository interfaces from core through the locator, so it imports no
  sibling feature.
- `lib/features/dashboard/ui/app_bar.dart`: "Import / export" menu entry.
- `docs/data-import-export.md`: format description with an example of each record type.
- Uses the existing `file_picker` and `share_plus`. No migration, no permission, no
  `api/openapi.yaml` change, no server or web change.
