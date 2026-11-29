## 1. Core domain

- [x] 1.1 Delete `packages/core/lib/features/activity_tracking/` after confirming nothing imports it
- [x] 1.2 Add `WorkoutPlace`, `Exercise`, `Equipment` in `packages/core/lib/features/workouts/domain/` with `profileId`, timestamps, `deletedAt`, `archivedAt`, nullable notes and coordinates, `toJson`/`fromJson`
- [x] 1.3 Add `ExerciseSet` with every field nullable except `kind`, `WeightUnit` (kg, lb), `SetSide`, `SetKind`; keep unknown JSON keys on round trip
- [x] 1.4 Add `ExerciseEntry` with `exerciseId`, optional `placeId`/`equipmentId`, `performedAt`, `status`, `skipReason`, `note`, `sets`
- [x] 1.5 Add `groupWorkouts` (60-minute gap, start, end, day of start, unknown duration) and set formatting (`22 × 20+20 kg`, `15 ?`, `RIR 1–2`, rest `3 min 30 s`)
- [x] 1.6 Add `previousEntryFor` selection rule (same equipment, then place, then any; skipped ignored) and `prefillSet` (set i, else last saved set, side switching, no time copied)
- [x] 1.7 Add repository interfaces and sync adapters for `workout_place`, `exercise`, `equipment`, `exercise_entry` (scope is the profile)
- [x] 1.8 Unit tests: JSON round trip with unknown keys, empty set, grouping across midnight and at exactly 60 minutes, formatting, lb conversion, pre-fill order and side switching, sync payloads

## 2. Database and repositories

- [x] 2.1 Add `V021AddWorkouts` with the four tables and indexes `(profile_id, exercise_id, performed_at)` and `(profile_id, performed_at)`, register it, set `currentVersion` to 21
- [x] 2.2 Add the same tables and indexes to `V001InitialSchema`
- [x] 2.3 Add sqflite repositories in `lib/features/workouts/data/sqlite/`: upsert, soft delete, lists without deleted rows, `findAll` with them, entries by day range, previous entries by exercise
- [x] 2.4 Repository tests: upsert on the same id, soft delete hidden from lists, sets JSON round trip, fresh install schema equals migrated schema

## 3. Sync

- [x] 3.1 Add sync repositories and register the four adapters in `SyncAdapterRegistry`
- [x] 3.2 Register the repository interfaces in `lib/common/service_registry.dart`
- [x] 3.3 Add a `workouts_isolation` rule to `analysis_options.yaml`
- [x] 3.4 Syncer tests in `test/features/workouts/` through a real folder sync: entry with sets pushed as one entity, unlinked profile skipped, later `updatedAt` wins, soft delete arrives as deleted
- [x] 3.5 Server test: an `exercise_entry` entry is stored and pulled through `sync_entries`

## 4. UI

- [x] 4.1 Add `WorkoutsCubit` and `WorkoutsScreen`: derived workouts newest first, empty state, add action, "Workouts" entry in `lib/features/dashboard/ui/app_bar.dart`
- [x] 4.2 Add `ExercisePickerSheet`: search, recent first, create from typed name, place and equipment chips with the last place pre-selected, create place and equipment inline
- [x] 4.3 Add `ExerciseEntryCubit` and `ExerciseEntryScreen`: previous entry, sets with time and rest, set editor with side toggle, reps and weight steppers, unit and implements, RIR chips 0–4+ and "?", more fields, "+ set", "Add N sets", status menu with skip reason, entry note, "since last set" counter
- [x] 4.4 Edit and delete for sets and entries, including editing and clearing set time
- [x] 4.5 Exercise, place and equipment edit sheets: technique note, reference link, unit, setup and load notes, archive
- [x] 4.6 Widget tests: one-tap repeat of last time, side switch, empty sets, unknown unit, skipped and not-counted display, overflow at 360 px width

## 5. Verification

- [x] 5.1 `flutter analyze` and `make arch`
- [x] 5.2 `dart test` in `packages/core` and `packages/server`, and `flutter test`
- [x] 5.3 `make test` and `review-ui` on the new widgets
- [ ] 5.4 Check on a phone: log a gym workout live, an impulse home set, a vague "4 sets to failure" entry, a skipped machine, and sync between two devices
