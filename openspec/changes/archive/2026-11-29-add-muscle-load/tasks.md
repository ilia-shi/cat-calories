## 1. Muscle groups and load

- [x] 1.1 Add `MuscleGroup` (21 keys, title, body region, `fromKey` returning null) and `ExerciseMuscle` `{muscle, role}`; store as `muscles_json` on `Exercise`, keeping unknown keys
- [x] 1.2 Add `muscleLoad(entries, exercises, windowEnd)`: 7-day window, working sets of done entries, primary 1 / secondary 0.5, per side, total as mean rounded to 0.5, untagged sets counted apart
- [x] 1.3 Add colour band mapping (0, <6, 6–<10, 10–20, >20) and weekly totals for the last 8 windows
- [x] 1.4 Unit tests: the four scenarios of "Sets per muscle and side", Monday window, untagged sets, unknown muscle key round trip

## 2. Body measurements

- [x] 2.1 Add `BodyMeasurementKind` (key, unit, per-side flag, linked muscles), `BodyMeasurement` with decimal value, optional side and note, day `YYYY-MM-DD`, soft delete, UUID v5 id of profile, kind, side, day
- [x] 2.2 Add validation (no future day, value above 0, two decimals) and formatting (`75.85 kg`, `31.8 cm (+0.8)`)
- [x] 2.3 Unit tests: id stability, one value per kind/side/day, link table, change over 8 windows

## 3. Database and sync

- [x] 3.1 Add `V022AddMuscleLoad`: `muscles_json` on `exercises`, table `body_measurements` with index `(profile_id, kind, day)`; register it, set `currentVersion` to 22, mirror both in `V001InitialSchema`
- [x] 3.2 Read and write `muscles_json` in the exercise repository and the `exercise` sync payload
- [x] 3.3 Add the sqflite `BodyMeasurement` repository (upsert that clears `deleted_at`, soft delete, list by kind and day range) and register its interface in `lib/common/service_registry.dart`
- [x] 3.4 Add `BodyMeasurementSyncAdapter` (entity type `body_measurement`, scope is the profile) and register it in `SyncAdapterRegistry`
- [x] 3.5 Tests: fresh install schema equals migrated schema, measurement upsert on the same id, clear then re-enter, folder sync of a measurement and of an exercise with muscles, later `updatedAt` wins
- [x] 3.6 Server test: a `body_measurement` entry is stored and pulled through `sync_entries`

## 4. Body map and Muscles screen

- [x] 4.1 Spike: copy front/back SVG path data from an MIT source into `assets/body_map/` with its LICENSE, add `path_drawing`, render both views in a `CustomPainter`, confirm separate left/right paths or clip at the midline, confirm `Path.contains` hit tests. If it fails, ship 4.3–4.5 without the map and note it in this file
- [x] 4.2 Add region → muscles mapping (front/back deltoid, front/back forearm, upper back, glutes) and the `BodyMap` widget: per-side colours, highest muscle per region, L/R labels, tap callback, tagging mode (primary / secondary / clear)
- [x] 4.3 Add `MusclesCubit` and `MusclesScreen`: window selector, body map, legend, muscle table with sets, L/R split, 8-week sparkline, linked measurement, "no muscle group" line, "Muscles" entry in the app menu
- [x] 4.4 Add `MuscleDetailScreen`: weekly sets per side and linked circumference as stacked charts on one time axis, body weight and waist as context, the window's exercises
- [x] 4.5 Add `BodyMeasurementSheet` (all kinds, latest value as hint, partial save, note, clear) and the muscle tagging section on the exercise sheet
- [x] 4.6 Widget tests: asymmetric colouring, shared region choice, tagging taps cycle, dash for missing measurement, overflow at 360 px width

## 5. Verification

- [x] 5.1 `flutter analyze` and `make arch`
- [x] 5.2 `dart test` in `packages/core` and `packages/server`, and `flutter test`
- [x] 5.3 `make test` and `review-ui` on the new widgets
- [ ] 5.4 Check on a phone: tag exercises, enter measurements, read the Muscles screen and a muscle detail after a real workout, and sync between two devices
