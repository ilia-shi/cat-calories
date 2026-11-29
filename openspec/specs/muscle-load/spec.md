# muscle-load Specification

## Purpose
Show how much load each muscle group got, per side, from working sets of the workout
diary, on a body map, a muscle table and a muscle detail.
## Requirements
### Requirement: Fixed muscle group list
The system SHALL offer the muscle groups chest, front delts, side delts, rear delts,
biceps, triceps, forearm flexors, forearm extensors, traps, lats, upper back, lower
back, abs, obliques, glutes, abductors, adductors, quads, hamstrings, calves and neck,
stored by text key. A key this app version does not know SHALL be kept and not shown.

#### Scenario: Unknown key from a newer version
- **WHEN** a pulled exercise names a muscle key this version does not know
- **THEN** the exercise is saved with that key and the key is written back unchanged on the next edit

### Requirement: Muscles of an exercise
The system SHALL let the user mark muscle groups of an exercise as primary or secondary,
by tapping the body map or from a list, and SHALL NOT require any.

#### Scenario: Tagging by taps
- **WHEN** the user taps the biceps region once and the forearm region twice on the exercise sheet
- **THEN** biceps is saved as primary and the forearm muscles of that view as secondary

#### Scenario: Untagged exercise
- **WHEN** an exercise has no muscle groups and two of its sets fall in the window
- **THEN** the muscle table shows "no muscle group: 2 sets"

### Requirement: Sets per muscle and side
For a 7-day window the system SHALL count, per muscle group and side, the working sets
of done entries: 1 for each set where the muscle is primary and 0.5 where it is
secondary. A left-side set SHALL count for the left side only, a right-side set for the
right side only, and a set with side both or no side for both sides. Warm-up sets and
sets of skipped or not-counted entries SHALL NOT count. The muscle's total SHALL be the
mean of its two sides, rounded to the nearest 0.5.

#### Scenario: Bilateral and unilateral sets
- **WHEN** a primary biceps exercise has 3 sets `L+R`, 3 sets `L` and 3 sets `R` in the window
- **THEN** biceps shows 6 on the left, 6 on the right and 6 in total

#### Scenario: One side only
- **WHEN** a primary biceps exercise has 3 sets `L` and no other sets in the window
- **THEN** biceps shows 3 on the left, 0 on the right and 1.5 in total

#### Scenario: Secondary muscle
- **WHEN** an exercise with primary lats and secondary biceps has 4 sets `L+R`
- **THEN** lats get 4 and biceps get 2 on each side

#### Scenario: Warm-up and not counted
- **WHEN** an entry has 1 warm-up set and 3 working sets, and another entry is not counted
- **THEN** only the 3 working sets of the first entry count

### Requirement: Load window
The system SHALL compute load for the 7 calendar days ending on the selected day, today
by default, and SHALL let the user move the window back and forward by 7 days.

#### Scenario: Monday
- **WHEN** today is Monday and sets were done on the previous Thursday
- **THEN** those sets count in the default window

### Requirement: Body map
The Muscles screen SHALL show a schematic body in front and back views, colour each
region by the highest total among its muscles for each side separately, and mark the
person's left and right on each view. Colour bands SHALL be: 0 grey, above 0 and below 6
pale, 6 to below 10 light, 10 to 20 full, above 20 a warning colour, with a legend that
calls the bands a guide. Tapping a region SHALL open the detail of its muscle, or a
choice when the region shows several muscles.

#### Scenario: Asymmetric week
- **WHEN** the window has 12 left and 4 right sets for forearm extensors
- **THEN** in the back view the left forearm is full colour and the right forearm is pale

#### Scenario: Tapping a shared region
- **WHEN** the user taps the front-view deltoid
- **THEN** the screen offers front delts and side delts

### Requirement: Muscle table
Under the body map the system SHALL list muscle groups by body region with their total
sets in the window, the left/right values when they differ by 1 set or more, a trend of
weekly totals for the last 8 windows, and the latest linked measurement with its change
over the same 8 windows.

#### Scenario: Linked measurement shown
- **WHEN** the left upper arm was measured 8 weeks ago at 31.0 cm and yesterday at 31.8 cm
- **THEN** the biceps and triceps rows show `L 31.8 cm (+0.8)`, a per-side kind naming its side

#### Scenario: No measurement
- **WHEN** a muscle's linked kind was never measured
- **THEN** its measurement cell shows a dash

### Requirement: Muscle detail
The system SHALL show for one muscle group its weekly sets per side and its linked
circumference on one shared time axis as two stacked charts, body weight and waist as
context, and the exercises that counted for it in the window with their sets.

#### Scenario: Opening biceps
- **WHEN** the user opens biceps
- **THEN** the screen shows weekly biceps sets, the upper arm circumference per side, body weight and waist on the same time range, and this window's biceps exercises
