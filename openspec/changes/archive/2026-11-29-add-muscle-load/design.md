## Context

This change builds on `add-workout-diary` and must be applied after it: it reads
`Exercise` and `ExerciseEntry` with their sets, sides, kinds and statuses, and adds a
muscle list to `Exercise`.

The user wants to see which muscles got how much load and, in the same place, the
circumference of the body part over each muscle. The Telegram diary already holds
occasional "Sizes" messages (waist ~91 cm, weight 75.85 kg), and its sets show strong
left/right differences (left side to failure at `#0`, right side with 2–4 in reserve),
so load must be visible per side.

## Goals / Non-Goals

**Goals:**
- One screen shows the load each muscle got in a week, per side, and the circumference
  of the body part over it.
- Load is counted from sets alone, so every set field of the diary stays optional and
  machines from different gyms stay comparable.
- Tagging exercises with muscles is optional and done once per exercise.

**Non-Goals:**
- Personal set targets per muscle; the colour bands are fixed.
- A "hard sets only" filter by reps in reserve.
- Per-exercise progress charts and estimated 1RM.
- Body fat estimation, progress photos.
- Measurements in the calendar, the LLM export or the web client.

## Decisions

### Muscle groups: a fixed list in core

`MuscleGroup` is an enum stored by text key, like `DayMetric`, so a key from a newer
version survives. The list is finer than a body drawing can show, because the diary
trains parts a coarse list merges (lateral raises vs rear-delt fly, wrist curls vs
reverse wrist curls, abductor vs glute bridge):

chest, front delts, side delts, rear delts, biceps, triceps, forearm flexors, forearm
extensors, traps, lats, upper back, lower back, abs, obliques, glutes, abductors,
adductors, quads, hamstrings, calves, neck.

An exercise holds a list of `{muscle, role}` with role primary or secondary, inside the
`exercise` entity (no new sync type). The list is optional: tagging is offered on the
exercise sheet by tapping the body map (one tap primary, second tap secondary, third
tap clears) or from a chip list. Sets of untagged exercises are shown as one line "no
muscle group: N sets", so nothing disappears silently.

Alternative: a built-in name-to-muscle dictionary. Rejected: the user's names mix
Russian, English and notes ("Pulldown machine (раздельные рукоятки)"); about fifty
exercises are tagged once by hand.

### Load is fractional sets per side in a 7-day window

Volume landmarks for hypertrophy are expressed as hard sets per muscle per week, and a
set count needs no weight, unit or RIR, which keeps every field optional and machines
from different gyms comparable. Tonnage (reps × kg) was rejected for the same reason:
`lb`, unknown units, bands and bodyweight would break it.

Rules, all in core:
- Counted: sets of kind working in entries with status done. Warm-up sets, skipped and
  not-counted entries are not counted. An empty set counts, so "4 sets to failure"
  gives 4.
- A primary muscle gets 1 per set, a secondary 0.5.
- Side: a set with side left adds to the left side only, right to the right only, both
  or none to both sides. A muscle's value is shown per side; its single number is the
  mean of the two sides, rounded to 0.5. So `L+R` ×3 plus `L` ×3 plus `R` ×3 is 6 on
  each side and 6 in total, and three left-only sets show 3 left, 0 right.
- Window: the 7 calendar days ending on the selected day, today by default; arrows
  move by 7 days. A rolling window avoids an empty map every Monday.
- Colour bands, fixed for now: 0 grey; above 0 and below 6 pale; 6 to below 10 light;
  10 to 20 full colour; above 20 a warning hue. The bands follow the common 10–20
  weekly sets guideline and are labelled as a guide, not a target.

### Body map drawn from vendored SVG paths

Drawing the body is feasible without art work: MIT-licensed front and back muscle
outlines exist (react-native-body-highlighter by HichamELBSI, reused by the Flutter
packages flutter_body_heatmap, muscle_map, flutter_body_highlighter). The path data is
copied into `assets/body_map/` with the licence kept, parsed with `path_drawing`, and
drawn by a `CustomPainter`, one filled path per region, hit-tested with
`Path.contains` for taps. A package widget was rejected: their muscle lists are fixed
and coarser than `MuscleGroup`, and the map must also serve tagging.

Map regions are coarser than muscles, so each region lists its muscles and is coloured
by the highest value among them:
- the front-view deltoid shows front and side delts, the back-view deltoid rear and
  side delts;
- the front-view forearm shows flexors, the back-view forearm extensors;
- the back-view upper back shows lats and upper back; glutes show glutes and abductors.

Each half of the body is coloured by its own side. In the front view the person's left
is on the viewer's right; the painter follows anatomy, and a small "L"/"R" label marks
each half so the mirror is never guessed.

The first task is a spike: render both views, check that left and right halves are
separate paths (or split them at the midline), and check taps. If it fails, the screen
ships with the muscle table alone and the map follows in its own change.

### The muscle table is the primary view; the map is the overview

The map shows one week at a glance but no trend and no numbers. Under it, a table of
muscles grouped by body region: sets in the window, left/right split when they differ
by 1 set or more, an 8-week sparkline of weekly sets, and the latest linked
measurement with its change over the same 8 weeks. Tapping a muscle (in the map or the
table) opens the muscle detail: weekly sets per side as bars and the linked
circumference as a line, two charts stacked on one shared time axis rather than one
chart with two y-axes, and the exercises that hit the muscle in the window.

### Body measurements: a separate entity with decimals

`BodyMeasurement`: `kind`, optional `side` (left, right), `day` as `YYYY-MM-DD`,
`value` as a decimal, optional `note`, soft delete. Kinds and units: body weight (kg);
waist, hips, chest, shoulders, neck (cm); upper arm, forearm, thigh, calf (cm, per
side). The id is a UUID v5 of profile, kind, side and day, so one value per kind, side
and day, the later `updatedAt` winning, as with `DayMetric`.

`DayMetric` was considered and rejected: it stores whole numbers (75.85 kg, 90.5 cm do
not fit without unit tricks), and its screen and the calendar iterate
`DayMetric.values`, so a dozen measurements would flood them.

Link of circumferences to muscles, fixed in core: upper arm → biceps, triceps; forearm
→ forearm flexors and extensors; chest → chest, lats, upper back; shoulders → front,
side and rear delts; neck → neck, traps; waist → abs, obliques; hips → glutes,
abductors; thigh → quads, hamstrings, adductors; calf → calves. Body weight links to
no muscle and is shown in every muscle detail as context, because a circumference
grows with fat as well as muscle; the waist line next to an arm line tells which.

Measurements are entered from the Muscles screen ("Measure" opens a sheet listing all
kinds with the last value pre-filled, any subset can be saved) and from the muscle
detail for its linked kind.

### Feature placement

Both parts live in the `workouts` feature from `add-workout-diary`
(`packages/core/lib/features/workouts/` and `lib/features/workouts/`): the muscle list
is part of `Exercise`, and the Muscles screen reads entries and measurements together.
A separate `body` feature was rejected, because its only reader would be this screen.

### UI

- Menu entry "Muscles" opens `MusclesScreen`: window selector, body map front and back,
  legend, muscle table, "Measure" action.
- `MuscleDetailScreen` and `BodyMeasurementSheet` open from it.
- The exercise sheet from `add-workout-diary` gets a muscle tagging section using the
  same map.

## Risks / Trade-offs

- Sets per muscle ignore effort: a set at RIR 5 counts like one to failure → RIR is
  optional and often missing; a "hard sets only" filter can come later.
- The fixed colour bands may not suit every muscle (forearms and calves often take more)
  → bands are labelled as a guide; personal targets are a later increment.
- The SVG source may not split left and right → the spike checks it first, and the
  painter can clip each region at the body's midline.
- Fifty exercises need tagging before the map means anything → untagged sets are shown
  as their own line, so the gap is visible rather than hidden.

## Migration Plan

`V022AddMuscleLoad` adds `muscles_json` (nullable text) to `exercises` and creates
`body_measurements`. Existing exercises have no muscles until tagged. Rollback is
leaving the column and table unused.

## Open Questions

- Should the window be 7 rolling days only, or also offer calendar weeks for history?
