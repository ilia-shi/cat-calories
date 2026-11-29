# data-import-export Specification

## Purpose
Export and import of the workout diary and of metrics as JSON files: the two scopes,
the file format, validation, merge by id, profile handling and the Import / export
screen.

## Requirements
### Requirement: Two transfer scopes
The system SHALL export and import two scopes separately, each as one JSON file: the
workouts scope with places, equipment, exercises and exercise entries with their sets,
and the metrics scope with day metrics and body measurements. Each file SHALL carry a
header with `format` (`cat_calories.workouts` or `cat_calories.metrics`), `version`,
`exported_at` and `profile_id`, and one array per record type.

#### Scenario: Exporting workouts
- **WHEN** the user exports workouts from a profile with 2 places, 5 exercises and 40
  entries
- **THEN** the file has `format` `cat_calories.workouts`, 2 places, 5 exercises and 40
  entries with their sets, and no day metrics or body measurements

#### Scenario: Importing a file of the other scope
- **WHEN** the user picks a metrics file in the workouts import
- **THEN** the import is rejected with a message naming both scopes and nothing is
  written

### Requirement: Lossless export
The export SHALL write each record in its sync payload shape, including set keys the
app does not know, and SHALL leave out deleted records, except a place, equipment or
exercise that an exported entry references, which SHALL be written with its
`deleted_at`. Importing an exported file into an empty profile SHALL reproduce every
exported record.

#### Scenario: Deleted entry
- **WHEN** a profile has 40 entries and 3 of them are deleted
- **THEN** the file holds 37 entries

#### Scenario: Restored entry
- **WHEN** a deleted entry is restored and the user exports again
- **THEN** the file holds the entry

#### Scenario: Round trip
- **WHEN** a workouts file is exported and imported into an empty profile
- **THEN** every entry has the same exercise, place, equipment, time, status, note and
  sets, including a set key written by a newer app version

### Requirement: Hand-made files
The import SHALL accept every time as milliseconds or as ISO 8601, reading a time
without an offset as local time. It SHALL use the import time for a missing
`updated_at`, the entry's `performed_at` or else the import time for a missing
`created_at`, `manual` for a missing day metric `source`, `done` for a missing entry
`status` and `working` for a missing set `kind`. It SHALL ignore `profile_id` of each
record and the `id` of metric records. The format SHALL be documented with an example
of every record type in `docs/data-import-export.md`.

#### Scenario: ISO time without metadata
- **WHEN** an entry has `performed_at` `2026-03-14T18:30`, no `created_at` and no
  `updated_at`
- **THEN** it is stored at 18:30 local time on 14 March 2026, created at that time and
  updated at the import time

#### Scenario: Measurement without id
- **WHEN** a body measurement has kind `waist`, day `2026-03-14`, value 91 and no id
- **THEN** it is stored with the id derived from the current profile, `waist`, no side
  and that day

### Requirement: Validation before writing
The import SHALL validate the whole file before writing any record and SHALL reject the
file if any error is found, listing every error with the array, the index, the record id
when present and the reason. A file SHALL be rejected for a missing or other-scope
`format`, a `version` above the supported one, a missing required field, a field of the
wrong type, a workout id repeated within its array, a reference that resolves neither to
a record of the file nor to a stored record of the current profile, a workout id already
used by another profile on the phone, an unknown metric key, measurement kind or muscle, a side missing on a per-side kind or present on another kind, a
day not in `YYYY-MM-DD` form, and a value the app would refuse to save.

#### Scenario: Unknown exercise
- **WHEN** entry 41 of a file of 300 entries names `exercise_id` `bench` that is neither
  in the file nor in the profile
- **THEN** the import is rejected, the error names `entries[41]` and `bench`, and none
  of the 300 entries is written

#### Scenario: Several errors
- **WHEN** a file has a repeated exercise id and a measurement with kind `waste`
- **THEN** both errors are listed

#### Scenario: Hand-made file imported into a second profile
- **WHEN** a file without `profile_id` was imported into profile A and is then imported
  into profile B
- **THEN** the import is rejected with a message to set `profile_id` in the header

#### Scenario: Newer version
- **WHEN** the file has `version` 2 and the app supports version 1
- **THEN** the import is rejected with a message to update the app

### Requirement: Merge by id
The import SHALL add a record whose id is not stored, SHALL replace a stored record only
when the file's `updated_at` is later, and SHALL keep the stored record otherwise,
whether that record is deleted or not. The import SHALL never delete a stored record and
SHALL never match records by name.

#### Scenario: Same file twice
- **WHEN** the user imports a file and then imports it again
- **THEN** the second import adds and updates nothing

#### Scenario: Edited in the app after export
- **WHEN** an entry was edited in the app after the file was exported, and the file is
  imported
- **THEN** the entry keeps the edit

#### Scenario: Regenerated hand-made file
- **WHEN** a hand-made file without `updated_at` is imported, corrected and imported
  again with the same ids
- **THEN** the corrected records replace the first import and no record is duplicated

#### Scenario: Deleted after export
- **WHEN** an entry was deleted in the app after the file was exported, and the file is
  imported
- **THEN** the entry stays deleted

#### Scenario: Two exercises with one name
- **WHEN** the profile has an exercise `Bench press` and the file has another exercise
  `Bench press` with a different id
- **THEN** the profile holds two exercises named `Bench press`

### Requirement: Import into the current profile
The import SHALL store every record in the current profile. It SHALL derive the id of
every metric record from the current profile. When the header `profile_id` is present
and differs from the current profile, it SHALL replace every workout id and every
reference to it by UUID v5 of the current profile and the id in the file; otherwise it
SHALL keep workout ids.

#### Scenario: File from another profile on the same phone
- **WHEN** a workouts file exported from profile A is imported into profile B
- **THEN** B gets new records with new ids, A's records are unchanged, and importing the
  file into B again adds nothing

#### Scenario: Metrics from another profile
- **WHEN** a metrics file from profile A holds steps for 2026-03-14 and profile B
  already has steps for that day with an earlier `updated_at`
- **THEN** B holds one steps value for that day, the one from the file

### Requirement: Import preview
Before writing, the import SHALL show for each record type how many records are new,
will be updated and are unchanged, and SHALL write only after the user confirms. After
writing it SHALL report the counts written.

#### Scenario: Preview of a first import
- **WHEN** the user picks a workouts file with 3 places, 20 exercises and 300 entries
  into an empty profile
- **THEN** the preview shows 3, 20 and 300 new and nothing is written until the user
  confirms

#### Scenario: Cancel
- **WHEN** the user closes the preview without confirming
- **THEN** nothing is written

### Requirement: Import / export screen
The app menu SHALL open an Import / export screen with an export and an import action
for workouts and for metrics. Export SHALL write the file to the documents directory and
open the share sheet. Import SHALL let the user pick one JSON file. Imported records
SHALL be ordinary local records, sent to other devices by the next sync.

#### Scenario: Export from the menu
- **WHEN** the user opens Import / export and taps Export under Metrics
- **THEN** a file named `cat_calories_metrics_<date and time>.json` is saved and the
  share sheet opens

#### Scenario: Import reaches the server
- **WHEN** 300 entries are imported and the profile syncs with a server
- **THEN** the server receives the 300 entries
