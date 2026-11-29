## Why

The user has kept a workout diary in Telegram since January 2026: one message per
workout in a home-made notation (`L 12x32.5kg#1-2`, `L+R 22x20+20kg`, `+2 min`). The
notation works but cannot be compared, charted or joined with food, steps and sleep that
the app already stores. The two logs (January to April across four gyms, September to
November in one gym) show what the app must cope with:

- Headers are unreliable. Dates are copied from the previous message and not updated
  (`Training | 8 Oct` posted on 10 and 12 October), `End:` is empty in many workouts,
  one day has two gym visits, one message mixes home and outdoor.
- The same machine name means different machines. Leg Extension is `130 lbs` in the
  Panevėžys gym and `50 kg` in Žemaitės g., the elliptical's fatburn mode shows 205 to
  235 kcal for 20 minutes in one gym and 120 to 161 kcal in another.
- Units vary or are missing (`kgs`, `lbs`, `14x15?`), weight is written per side, per
  dumbbell or total, and changes form mid-history (Leg Press `42.5+42.5kg`, later `90kg`).
- Detail varies from every set with reps in reserve to "4 sets to failure, no numbers".
- Sets are entered one by one during the workout, and the user copies the previous
  workout of the same type and edits it.

## What Changes

- New `workouts` feature. The primary record is an **exercise entry**: one exercise done
  once, with its sets. There is no workout object to start or finish. A workout is
  derived for display: entries closer than 60 minutes to each other form one workout.
- **Every field of a set is optional.** A set may hold only reps, only a duration, or
  nothing at all ("2 sets, probably to failure"). Reps in reserve is an optional range.
- **Places and equipment.** A place is a named location (a gym, home, an outdoor bar)
  with optional coordinates. Equipment is one machine, bar or band at a place, with its
  own weight unit, setup note and load note. An entry may name its place and equipment,
  and progress is compared on the same equipment, or on the same place when there is
  none.
- **Live entry.** Adding a set stamps the current time, so rest, start and end come for
  free. Fields are pre-filled from the matching set of the previous entry of the same
  exercise at the same place. After a left-side set the side switches to right.
- Set details from the diary: side (left, right, both), alternation chunk (`Lx2/Rx2`),
  rest-pause parts (`10/5/4/5`), warm-up/calibration marker, weight with unit and number
  of implements (`20+20kg` is 20 kg × 2), load note (band colour, backpack), duration,
  distance, machine level, heart rate, kcal, note.
- An entry can be marked **skipped** (machine busy, broken, no time) or **not counted**
  (wrong technique), and keeps its sets for reference.
- An exercise carries a technique note and a reference link, and can be archived.
- New synced entity types: `workout_place`, `exercise`, `equipment`, `exercise_entry`.
  The server keeps them in the sync log only.
- The unused draft in `packages/core/lib/features/activity_tracking/` is removed; its
  requirement notes move into this change's design.

Later increments, not part of this change: place detection by GPS, workout templates
(day A / day B), per-exercise progress charts and estimated 1RM, a rest timer with
sound, import of the Telegram history, workouts in the calendar and the LLM export,
Health Connect sessions. Muscle groups, the body map and body measurements follow in
the change `add-muscle-load`, which builds on this one.

## Capabilities

### New Capabilities

- `workouts`: recording exercise entries with optional set details, the exercise
  catalog, places and equipment, and the derived workout list.

### Modified Capabilities

- `sync`: `workout_place`, `exercise`, `equipment`, `exercise_entry` join the synced entity types and the profile scope, and the server
  keeps them in the sync log only.

## Impact

- `packages/core/lib/features/workouts/`: domain types, set formatting, workout grouping,
  repository interfaces, sync adapters. No Flutter imports.
- `packages/core/lib/features/activity_tracking/`: deleted.
- `lib/features/workouts/`: sqflite repositories, sync repositories, cubits, screens.
- `lib/database/migrations/v021_add_workouts.dart`, `v001_initial_schema.dart`,
  `migration_runner.dart`.
- `lib/common/service_registry.dart`, `lib/features/dashboard/ui/app_bar.dart`,
  `analysis_options.yaml` (new `workouts_isolation` rule).
- No new dependency, no permission, no `api/openapi.yaml` change, no web UI.
