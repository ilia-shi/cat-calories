# Import / export files

The app menu → **Import / export** saves and loads two kinds of JSON file:

| Scope | `format` | Arrays |
|---|---|---|
| Workouts | `cat_calories.workouts` | `places`, `equipment`, `exercises`, `entries` |
| Metrics | `cat_calories.metrics` | `day_metrics`, `body_measurements` |

The rules live in `packages/core/lib/features/data_transfer/domain/`; this page is
written for anyone, person or LLM, converting another log into one of these files.

## Header

```json
{
  "format": "cat_calories.workouts",
  "version": 1,
  "exported_at": "2026-11-29T17:00:00.000Z",
  "profile_id": "…"
}
```

- `format` and `version` are required. Version 1 is the only one so far.
- `exported_at` is informational.
- `profile_id` is the profile the file was exported from. **Leave it out in a converted
  file.** When it is present and differs from the profile you import into, every
  workout id is replaced by a new one derived from the target profile and the old id.
- Any array may be missing or empty.

## Times and days

- A **time** is milliseconds since 1970 (`1773505800000`) or ISO 8601
  (`"2026-03-14T18:30"`). ISO without an offset is local time on the phone; with `Z` or
  `+03:00` it is that instant. Export writes milliseconds.
- A **day** is a calendar date `"YYYY-MM-DD"`.

Every record may carry `created_at`, `updated_at` and `deleted_at` times:

- `updated_at` missing → the import time.
- `created_at` missing → `performed_at` for an entry, the import time for anything else.
- `deleted_at` present → the record is stored deleted.

## How an import merges

1. The whole file is checked first. Any error rejects the whole file and lists every
   problem with its place, such as `entries[41] (id e-3): exercise_id "bench" is not in
   the file or the profile`. Nothing is written.
2. A record whose id is not stored is added.
3. A record whose id is stored replaces it only when the file's `updated_at` is later.
   A tie or an earlier time keeps the stored record, deleted or not.
4. Import never deletes and never matches records by name: two exercises named
   `Bench press` with different ids stay two exercises.
5. Every record is stored in the profile you import into; `profile_id` of a record is
   ignored.

Before writing, the app shows per record type how many records are new, will be
updated and are unchanged.

### Converting a log: two rules

- **Keep ids stable across conversions.** An id is any non-empty text, unique within its
  array. Derive it from the content, such as `e-2026-03-14-3` for the third entry of
  14 March, so a corrected conversion updates the first import instead of adding a
  second copy.
- **Set `updated_at` to the time you generate the file, or leave it out.** Otherwise a
  corrected file with the same `updated_at` as the first import changes nothing.

## Workouts

References between records use ids. A reference may name a record of the same file or
one already stored in the profile.

### `places`

| Field | Required | Notes |
|---|---|---|
| `id` | yes | |
| `name` | yes | `"Home"`, `"Gym on Lenina"` |
| `latitude`, `longitude` | no | numbers |
| `archived_at` | no | time; hides the place from pickers |

### `exercises`

| Field | Required | Notes |
|---|---|---|
| `id` | yes | |
| `name` | yes | |
| `technique_note`, `reference_url` | no | text |
| `muscles` | no | list of `{"muscle": key, "role": "primary" \| "secondary"}`; role defaults to `primary` |
| `archived_at` | no | time |

Muscle keys: `chest`, `front_delts`, `side_delts`, `rear_delts`, `biceps`, `triceps`,
`forearm_flexors`, `forearm_extensors`, `traps`, `lats`, `upper_back`, `lower_back`,
`abs`, `obliques`, `glutes`, `abductors`, `adductors`, `quads`, `hamstrings`, `calves`,
`neck`. Any other key is an error.

### `equipment`

One machine, bar or band at one place. The same machine name in two gyms is two pieces
of equipment.

| Field | Required | Notes |
|---|---|---|
| `id` | yes | |
| `place_id` | yes | a place id |
| `name` | yes | `"Leg Extension"` |
| `exercise_id` | no | the exercise usually done on it |
| `weight_unit` | no | `kg` or `lb`; leave out when unknown |
| `setup_note` | no | `"pos 4/6"` |
| `load_note` | no | what its number means: `"plates per side, bar not counted"` |
| `archived_at` | no | time |

### `entries`

One exercise done once, with its sets.

| Field | Required | Notes |
|---|---|---|
| `id` | yes | |
| `exercise_id` | yes | an exercise id |
| `performed_at` | yes | time the exercise was started |
| `place_id`, `equipment_id` | no | ids |
| `status` | no | `done` (default), `skipped`, `not_counted` |
| `skip_reason` | no | text, for `skipped` |
| `note` | no | text |
| `sets` | no | list of sets, below |

### Sets

Every field is optional; `{}` is a valid set and means "a set was done", as in "4 sets
to failure". Keys the app does not know are kept.

| Field | Type | Notes |
|---|---|---|
| `completed_at` | time | |
| `side` | `left`, `right`, `both` | `L 12` is `left` |
| `reps` | whole number | for rest-pause, the total of `parts` |
| `weight` | number | the number on **one** implement as written |
| `weight_unit` | `kg`, `lb` | leave out when unknown |
| `implements` | whole number | `20+20kg` is weight 20, implements 2 |
| `load_note` | text | `"red band"`, `"backpack"` |
| `duration_seconds` | whole number | |
| `distance_meters` | number | |
| `level` | text | a machine level as shown, `"21/25"` |
| `heart_rate` | whole number | |
| `kcal` | number | |
| `rir_min`, `rir_max` | whole numbers | reps in reserve as felt: `#1-2` is 1 and 2, `#0` is 0 and 0 |
| `kind` | `working`, `warmup` | default `working` |
| `chunk` | whole number | reps alternated between sides in groups: `Lx2/Rx2` is 2 |
| `parts` | list of whole numbers | mini-sets of a rest-pause set |
| `note` | text | |

### Example

The Telegram lines

```
14.03 Home
Bench press L 12x32.5kg#1-2, R 10x32.5kg#0
Leg Extension (machine 3) 4 sets to failure
```

become

```json
{
  "format": "cat_calories.workouts",
  "version": 1,
  "places": [
    {"id": "home", "name": "Home"}
  ],
  "equipment": [
    {"id": "home-leg-extension", "place_id": "home", "name": "Leg Extension",
     "setup_note": "machine 3"}
  ],
  "exercises": [
    {"id": "bench-press", "name": "Bench press",
     "muscles": [{"muscle": "chest"}, {"muscle": "triceps", "role": "secondary"}]},
    {"id": "leg-extension", "name": "Leg Extension",
     "muscles": [{"muscle": "quads"}]}
  ],
  "entries": [
    {
      "id": "e-2026-03-14-1",
      "exercise_id": "bench-press",
      "place_id": "home",
      "performed_at": "2026-03-14T18:30",
      "updated_at": "2026-11-29T20:00",
      "sets": [
        {"side": "left", "reps": 12, "weight": 32.5, "weight_unit": "kg",
         "rir_min": 1, "rir_max": 2},
        {"side": "right", "reps": 10, "weight": 32.5, "weight_unit": "kg",
         "rir_min": 0, "rir_max": 0}
      ]
    },
    {
      "id": "e-2026-03-14-2",
      "exercise_id": "leg-extension",
      "place_id": "home",
      "equipment_id": "home-leg-extension",
      "performed_at": "2026-03-14T18:50",
      "updated_at": "2026-11-29T20:00",
      "sets": [
        {"rir_min": 0, "rir_max": 0}, {"rir_min": 0, "rir_max": 0},
        {"rir_min": 0, "rir_max": 0}, {"rir_min": 0, "rir_max": 0}
      ]
    }
  ]
}
```

Alternating sides `Lx2/Rx2 10/10` is one set per side with `chunk: 2`:
`{"side": "left", "reps": 10, "chunk": 2}` and `{"side": "right", "reps": 10, "chunk": 2}`.
A rest-pause `8+3+2` is `{"reps": 13, "parts": [8, 3, 2]}`.

## Metrics

Ids of metric records are always derived from the profile, the kind and the day, so
`id` may be left out. One day holds one value per metric (per source) and one value per
measurement kind and side; two records for the same value in one file are an error.

### `day_metrics`

| Field | Required | Notes |
|---|---|---|
| `metric_key` | yes | `steps`, `sleep_minutes`, `burned_kcal` |
| `day` | yes | `YYYY-MM-DD`, not in the future |
| `value` | yes | whole number, 0 or above; sleep in minutes, at most 1440 |
| `source` | no | default `manual` |
| `note` | no | text |

### `body_measurements`

| Field | Required | Notes |
|---|---|---|
| `kind` | yes | see below |
| `side` | for per-side kinds | `left` or `right`; an error on other kinds |
| `day` | yes | `YYYY-MM-DD`, not in the future |
| `value` | yes | above 0, rounded to two decimals |
| `note` | no | text |

Kinds: `body_weight` (kg), `waist`, `hips`, `chest`, `shoulders`, `neck` (cm), and per
side `upper_arm`, `forearm`, `thigh`, `calf` (cm).

### Example

```json
{
  "format": "cat_calories.metrics",
  "version": 1,
  "day_metrics": [
    {"metric_key": "steps", "day": "2026-03-14", "value": 12450},
    {"metric_key": "sleep_minutes", "day": "2026-03-14", "value": 435}
  ],
  "body_measurements": [
    {"kind": "body_weight", "day": "2026-03-14", "value": 75.85},
    {"kind": "waist", "day": "2026-03-14", "value": 91},
    {"kind": "upper_arm", "side": "left", "day": "2026-03-14", "value": 31.8},
    {"kind": "upper_arm", "side": "right", "day": "2026-03-14", "value": 32.1}
  ]
}
```
