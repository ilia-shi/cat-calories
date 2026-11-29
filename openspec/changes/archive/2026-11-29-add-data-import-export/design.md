## Context

The user keeps a workout diary and body measurements in Telegram and will convert them
into a file by hand or with an LLM, then import it. Later the file is also a backup of
one profile that can be loaded into another profile or another phone.

Relevant code:
- `WorkoutPlace`, `Equipment`, `Exercise`, `ExerciseEntry` (with `ExerciseSet`) and
  `BodyMeasurement` in `packages/core/lib/features/workouts/domain/`, and
  `DayMetricEntry` in `packages/core/lib/features/metrics/domain/`, all have `toJson` /
  `fromJson` in the sync payload shape with millisecond timestamps.
- Workout records get a UUID v4 id (`newWorkoutRecordId`). `BodyMeasurement` and
  `DayMetricEntry` get a UUID v5 id from profile, kind (or metric), side (or source) and
  day (`bodyMeasurementId`, `dayMetricEntryId`), so one day holds one value.
- All six are soft-deleted through `deleted_at`.
- `Syncer` pushes every record the server or the own folder log has not seen, whatever
  its `updated_at`, so an imported record with an old `updated_at` still goes out.
- `CalorieExporter` writes a file to the documents directory and opens the share
  sheet; `file_picker` and `share_plus` are already dependencies.

## Goals / Non-Goals

**Goals:**
- Load a hand-made or exported file of workouts or metrics into the current profile
  without duplicates, however many times it is imported.
- Export each scope to a file that the import of any profile reads back losslessly.
- Reject a broken file as a whole, naming every problem, so the user fixes the
  converter and tries again.

**Non-Goals:**
- LLM markdown export of workouts (separate change), CSV, the Telegram notation parser.
- Calorie records, products, waking periods: they keep `CalorieExporter`.
- Deleting records through import, or exporting deleted records.
- Sync of anything new; no server, API or web change.

## Decisions

### JSON, one file per scope

The diary is a tree with references: sets and rest-pause parts inside an entry, muscles
inside an exercise, entries pointing at exercises, places and equipment. CSV would need
five files in an archive, would glue lists into strings and would drop unknown set keys.
JSONL brings streaming and appending, which a file of about 0.5 MB per year (about
5 000 sets of about 80 bytes) does not need, and makes every line carry a type. One JSON
document per scope is read by `jq`, Python or an LLM without extra steps.

Workouts:

```json
{
  "format": "cat_calories.workouts",
  "version": 1,
  "exported_at": "2026-11-29T17:00:00.000Z",
  "profile_id": "…",
  "places": [],
  "equipment": [],
  "exercises": [],
  "entries": []
}
```

Metrics uses `"format": "cat_calories.metrics"` with `day_metrics` and
`body_measurements`. Body measurements belong to Metrics although their code lives in
the `workouts` feature: like steps and sleep they are values per day, not parts of a
workout. Each record is written by its `toJson`, so the import of a newer app version
keeps set keys it does not know. Arrays may be missing or empty.

**Alternative considered:** one file with both scopes. Rejected: the user wants to
move the diary and the metrics separately, and a hand-made Telegram conversion covers
workouts and measurements at different times.

### Import accepts more than export writes

| Field | Export writes | Import accepts |
|---|---|---|
| `performed_at`, `completed_at`, `created_at`, `updated_at`, `archived_at` | milliseconds | milliseconds, or ISO 8601; without an offset it is local time |
| `created_at` | always | missing → `performed_at` for an entry, import time otherwise |
| `updated_at` | always | missing → import time |
| `profile_id` of a record | the profile | ignored; the record goes into the current profile |
| `id` of a workout record | UUID | required, any non-empty string, unique within its array |
| `id` of a metric record | the derived UUID | ignored; derived again |
| `source` of a day metric | as stored | missing → `manual` |
| `status`, set `kind` | as stored | missing → `done`, `working` |

A missing `updated_at` becoming the import time makes a regenerated hand-made file win
over its earlier import, which is what a user fixing a converter needs. The format
document says so and recommends setting `updated_at` to the generation time.

Time parsing lives in one core function used for every time field of the import; the
domain `fromJson` methods stay strict and unchanged, because sync relies on them.

### Validation: all or nothing

The whole file is parsed and checked before anything is written. Errors are collected,
not thrown at the first one, and each names the array, the index, the record id when
present, the field and the reason, for example
`entries[41] (id e-2026-03-14-3): exercise_id "bench" is not in the file or the profile`.

A file is rejected when:
- `format` is missing or names another scope, or `version` is above the supported one;
- a required field is missing or has the wrong type (`name` of a place or exercise,
  `exercise_id` and `performed_at` of an entry, `metric_key`, `day`, `value` of a day
  metric, `kind`, `day`, `value` of a measurement);
- a workout id repeats within its array;
- a reference does not resolve to a record of the file or a stored record of the
  current profile: `exercise_id`, `place_id`, `equipment_id` of an entry,
  `place_id` and `exercise_id` of equipment;
- a workout id is already used by a stored record of another profile, which happens when
  a hand-made file without `profile_id` is imported into a second profile;
- a muscle of an exercise, a metric key or a measurement kind is unknown to this app version, a side is missing on
  a per-side kind or given on another, a day is not `YYYY-MM-DD`, or the value fails
  `dayMetricError` / `bodyMeasurementError`.

Unknown muscles, metric keys and kinds are rejected although sync keeps them: in a hand-made file
an unknown key is a typo that would vanish from every screen. A file from a newer app
version is imported after updating the app.

A partially valid file is not imported in part. Skipping bad records would silently lose
diary days, and the user cannot tell which ones.

**Alternative considered:** import the valid records and report the rest. Rejected for
the reason above; the error list gives the same information without a half-imported
profile.

### Merge by id, later `updated_at` wins

For each record of the file after id re-derivation:

| Stored record with the same id | Result | Counted as |
|---|---|---|
| none | added | new |
| `updated_at` earlier than the file's | replaced by the file's | updated |
| `updated_at` equal or later, deleted or not | kept | unchanged |

The rule is the one sync uses, so an import followed by sync gives the same state on
every device. Import never deletes a stored record. A stored record deleted after the
file was made stays deleted, because its deletion set a later `updated_at`. A record
deleted earlier comes back, which is the expected effect of restoring an old backup.

Two exercises with the same name stay two exercises: names are never matched.

### Export leaves deleted records out

Records with `deleted_at` are not exported. A restored record has no `deleted_at` and is
exported again with no extra logic. One exception keeps a file importable: a place,
piece of equipment or exercise referenced by an exported entry is exported even when
deleted, with its `deleted_at`, and the import stores it deleted. The UI cannot delete
catalog records today, so the exception matters only for records deleted through sync
or a later version.

### Profiles

Every record is stored with the current profile.

- **Metric records:** the id is always derived again from the current profile with
  `dayMetricEntryId` / `bodyMeasurementId`. Re-deriving in the same profile yields the
  stored id, so one rule covers both cases.
- **Workout records:** when the header `profile_id` is present and differs from the
  current profile, every id becomes UUID v5 of `<current profile>|<id in file>` in a
  fixed namespace, and every reference is mapped the same way. Otherwise ids are kept.
  Without the mapping, a file exported from profile A and imported into profile B on the
  same phone would hit A's rows with the same ids and either do nothing or move them to
  B. The mapping is deterministic, so a second import into B finds the first one's rows.
- A hand-made file without `profile_id` keeps its ids.

### Where the code goes

```
packages/core/lib/features/data_transfer/domain/
  transfer_scope.dart      TransferScope {workouts, metrics}, format names, version 1
  transfer_time.dart       parse milliseconds or ISO 8601
  workouts_file.dart       build from records; parse + validate into records
  metrics_file.dart        same for day metrics and body measurements
  transfer_ids.dart        workout id mapping for another profile
  import_plan.dart         ImportPlan: new / updated / unchanged per record type,
                           built from parsed records and the stored ones

lib/features/data_transfer/ui/
  data_transfer_screen.dart   two cards: Workouts, Metrics; Export and Import each
  data_transfer_cubit.dart    reads repositories through the locator, writes files
  import_preview_sheet.dart   counts per record type, or the error list
```

Core holds every rule, so validation, merge and id mapping are unit-tested without
Flutter. `lib/features/data_transfer` uses only repository interfaces from core and
`lib/common`, so `import_lint` stays clean; the dashboard menu, which may import leaf
features, opens the screen.

Export writes `cat_calories_workouts_<yyyy-MM-dd_HH-mm-ss>.json` or
`cat_calories_metrics_<…>.json` to the documents directory and opens the share sheet, as
`CalorieExporter` does. Import picks one `.json` file with `file_picker`.

## Risks / Trade-offs

- **Writes are not atomic across tables.** Repositories save one record at a time, so a
  crash mid-import leaves part of the file written. → Validation happens before the
  first write, and re-importing the same file finishes the rest without duplicates.
- **A file with a later `updated_at` overwrites edits made in the app.** That is the
  sync rule too. → The preview shows how many stored records will be updated before
  anything is written.
- **A hand-made file must invent ids and keep them across regenerations**, or each
  conversion adds a second copy of the diary. → The format document asks for stable ids
  (for example from date and position) and shows an example; the preview's "new" count
  makes an accidental duplicate visible.
- **Large hand-made files are read into memory.** About 0.5 MB per year of diary, well
  within a phone's memory.

## Open Questions

None.
