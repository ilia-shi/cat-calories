## 1. Core: file format and parsing

- [x] 1.1 Add `TransferScope` (`workouts`, `metrics`, format names, supported version 1) and the file header in `packages/core/lib/features/data_transfer/domain/`
- [x] 1.2 Add `parseTransferTime`: milliseconds or ISO 8601, local time without an offset, a typed error otherwise
- [x] 1.3 Add the workouts file: build from places, equipment, exercises, entries (deleted ones left out, referenced deleted catalog records kept); parse with the defaults of "Hand-made files" and collect every validation error with array, index, id and reason
- [x] 1.4 Add the metrics file: build from day metrics and body measurements; parse with derived ids, `manual` source default, known keys and kinds only, side rules, `YYYY-MM-DD` days, `dayMetricError` / `bodyMeasurementError`
- [x] 1.5 Add the workout id mapping for a file of another profile (UUID v5 of current profile and file id, references mapped alike)
- [x] 1.6 Add `ImportPlan`: per record type the new, updated and unchanged records against the stored ones, later `updated_at` wins, deleted stored records count as stored
- [x] 1.7 Unit tests: every scenario of the spec that does not need the UI, plus round trip with an unknown set key, references resolved from stored records, ISO with and without offset

## 2. App: screen and wiring

- [x] 2.1 Add `DataTransferCubit` in `lib/features/data_transfer/ui/`: export per scope (documents directory + share sheet), pick a file, parse, build the plan against the current profile's records, write the plan through the repository interfaces
- [x] 2.2 Add `DataTransferScreen` (Workouts and Metrics cards with Export and Import) and `ImportPreviewSheet` (counts per record type with confirm, or the error list)
- [x] 2.3 Add the "Import / export" entry to the menu in `lib/features/dashboard/ui/app_bar.dart`; add the `data_transfer_isolation` rule to `analysis_options.yaml`
- [x] 2.4 Widget tests: preview of a first import, cancel writes nothing, error list of a broken file, no overflow at 360 px width
- [x] 2.5 Integration test with the sqflite repositories: import, import again, import into a second profile, folder sync pushes the imported entries

## 3. Documentation

- [x] 3.1 Write `docs/data-import-export.md`: both formats, required and optional fields per record type, time forms, merge rule, profile rule, advice on stable ids and `updated_at` for converted files, an example of every record type including sets with side, chunk, parts and RIR range

## 4. Verification

- [x] 4.1 `flutter analyze` and `make arch`
- [x] 4.2 `dart test` in `packages/core` and `flutter test`
- [x] 4.3 `make test` and `review-ui` on the new widgets (the `test-web` step needs npm, missing here; no API change)
- [ ] 4.4 Check on a phone: export both scopes, import them into another profile, import a hand-made file of a few Telegram workouts, import it again
