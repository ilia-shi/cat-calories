# workouts Specification

## Purpose
Record workouts as exercise entries with optional set details, keep an exercise catalog
with places and equipment so numbers from different machines are not mixed, and show
workouts derived from entries close in time.
## Requirements
### Requirement: Exercise entry is the record
The system SHALL record a workout as exercise entries, each holding one exercise, its
sets, an optional place, optional equipment, a status and an optional note. The system
SHALL NOT require the user to start or finish a workout.

#### Scenario: Training on impulse
- **WHEN** the user opens Workouts, picks "Squats" and saves one set of 40 reps
- **THEN** an exercise entry with one set is saved and no other step is required

### Requirement: Derived workouts
The system SHALL group exercise entries into workouts for display: entries ordered by
time belong to one workout while the gap between the end of one entry and the start of
the next is at most 60 minutes. An entry's end is its last set's time, or its own time
when no set has one. A workout SHALL belong to the local calendar day of its start.

#### Scenario: Entries close together
- **WHEN** entries end at 18:55 and start at 19:20 and 19:45
- **THEN** they are shown as one workout

#### Scenario: Entries far apart
- **WHEN** one entry ends at 07:15 and the next starts at 12:30
- **THEN** they are shown as two workouts

#### Scenario: Workout across midnight
- **WHEN** a workout starts at 23:05 and its last set is at 01:20
- **THEN** it is shown on the day it started

#### Scenario: Unknown duration
- **WHEN** a workout has fewer than two set times
- **THEN** its duration is shown as a dash

### Requirement: Every set field is optional
The system SHALL accept a set with any combination of side, reps, weight, weight unit,
number of implements, load note, duration, distance, level, heart rate, kcal, felt reps
in reserve, kind, alternation chunk, rest-pause parts and note, including a set with none
of them. Kind SHALL default to working.

#### Scenario: Count only
- **WHEN** the user adds 4 empty sets and marks each as to failure
- **THEN** the entry shows 4 sets and no reps or weight

#### Scenario: Cardio as one set
- **WHEN** the user saves a set with 5 minutes, level "21/25", 158 bpm, 0.22 km and 75 kcal
- **THEN** the entry shows that set with those five values

### Requirement: Weight with unit and implements
The system SHALL store weight as entered together with a unit (kg, lb or unknown) and a
number of implements defaulting to 1, and SHALL show the total as weight × implements.
A set with an unknown unit SHALL be shown with "?". The set editor SHALL offer the
number of implements as choices `1` and `2` under the label `Implements`.

#### Scenario: Two dumbbells
- **WHEN** the user saves 22 reps with weight 20, unit kg and 2 implements
- **THEN** the set is shown as `22 × 20+20 kg`

#### Scenario: Unit not known
- **WHEN** the user saves weight 15 without a unit
- **THEN** the set is shown as `15 ?`

#### Scenario: Implements labelled
- **WHEN** the user opens the set editor
- **THEN** the choices `1` and `2` are shown under the label `Implements`

### Requirement: Felt reps in reserve
The system SHALL store reps in reserve as an optional range from a minimum to a maximum,
as felt by the user, and SHALL show an absent range as nothing rather than 0. The set
editor SHALL offer the values 0, 1, 2, 3, 4 and `5+`, where `5+` has no upper bound and
4 can be picked as a single value or as a range end. A stored value with no upper bound
SHALL be shown with its minimum and `+`.

#### Scenario: Range
- **WHEN** the user picks 1 and 2 as reps in reserve
- **THEN** the set shows `RIR 1–2`

#### Scenario: Not judged
- **WHEN** the user saves a set without reps in reserve
- **THEN** the set shows no reps in reserve

#### Scenario: Exactly four
- **WHEN** the user picks 4 as reps in reserve
- **THEN** the set shows `RIR 4`

#### Scenario: Five or more
- **WHEN** the user picks `5+`
- **THEN** the set shows `RIR 5+`

#### Scenario: Old four or more
- **WHEN** a set was stored with a minimum of 4 and no maximum
- **THEN** the set shows `RIR 4+`

### Requirement: Set time and rest
The system SHALL stamp a new set with the current time, SHALL let the user edit or clear
that time, and SHALL show the rest before a set as the difference between its time and
the previous set's time, rounded down to whole seconds.

#### Scenario: Rest shown
- **WHEN** one set is saved at 16:22:10 and the next at 16:25:40
- **THEN** the second set shows a rest of 3 min 30 s

#### Scenario: Entry made from memory
- **WHEN** the user clears the times of the sets of an entry
- **THEN** no rest is shown for those sets

### Requirement: Pre-fill from the previous entry
When the user adds a set, the system SHALL pre-fill its fields from the previous done or
not-counted entry of the same exercise, preferring the same equipment, then the same
place, then any place: set number i from that entry's set i, and past its last set from
the set just saved. Set time and reps in reserve SHALL NOT be copied. The previous
entry SHALL be shown above the current sets.

#### Scenario: Same as last time
- **WHEN** the previous entry at this place started with `L+R 12 × 32.5+32.5 kg`
- **THEN** the first new set is pre-filled with those values and saving it takes one tap

#### Scenario: Other gym ignored when this gym has history
- **WHEN** the exercise was done in gym A last week and in gym B yesterday, and the user is in gym A
- **THEN** the sets are pre-filled from gym A

#### Scenario: Reps in reserve start empty
- **WHEN** the user saves a set with `RIR 1–2`
- **THEN** the next set's draft has no reps in reserve

### Requirement: Side switching
After the user saves a left-side set, the next set SHALL default to the right side with
the same values. After a right-side set that followed a left-side set, the next set SHALL
default to the left side.

#### Scenario: Alternating sides
- **WHEN** the user saves `L 9 × 25 kg`
- **THEN** the next set is pre-filled as `R 9 × 25 kg`

### Requirement: Entry status
The system SHALL let the user mark an entry as done, skipped with an optional reason, or
not counted. Skipped and not-counted entries SHALL keep their sets and SHALL NOT be used
for pre-fill when skipped.

#### Scenario: Machine busy
- **WHEN** the user marks an entry as skipped with reason "busy"
- **THEN** the entry is shown greyed with "busy" and the next entry of that exercise is not pre-filled from it

#### Scenario: Wrong technique
- **WHEN** the user marks an entry as not counted
- **THEN** the entry is shown struck through with its sets

### Requirement: Exercise catalog
The system SHALL let the user create an exercise by typing its name in the picker, and
SHALL store an optional technique note and reference link per exercise. An archived
exercise SHALL be hidden from the picker and kept in history.

#### Scenario: New exercise while training
- **WHEN** the user types "Face Pull" in the picker and no such exercise exists
- **THEN** the picker offers to create it and opens its entry

#### Scenario: Archived exercise
- **WHEN** the user archives "Shoulder press machine"
- **THEN** it no longer appears in the picker and its past entries are still shown

### Requirement: Places and equipment
The system SHALL let the user create places with optional coordinates, and equipment at
a place with an optional weight unit, setup note and load note. An entry SHALL take an
optional place and optional equipment, and the place of the user's latest entry SHALL be
pre-selected for a new entry.

#### Scenario: Same name, different gyms
- **WHEN** "Leg Extension" equipment exists in gym A with unit lb and in gym B with unit kg
- **THEN** an entry in gym B uses kg and is pre-filled only from gym B entries when gym B has any

#### Scenario: No place
- **WHEN** the user saves an entry without a place
- **THEN** the entry is saved and shown without a place

### Requirement: Editing and deleting
The system SHALL let the user edit any field of a past entry or set, delete a set, and
delete an entry. A deleted entry SHALL disappear from every list.

#### Scenario: Correcting a typo
- **WHEN** the user changes the weight of a saved set from 120 to 20
- **THEN** the set shows 20 and the change syncs like any other edit

### Requirement: Workouts screen
The system SHALL open a Workouts screen from the app menu that lists derived workouts
newest first and SHALL offer adding an exercise from that screen. Each workout SHALL
show its day on its own line, its time range and duration after a clock icon, its
places after a place icon when it has any, and its entries newest first, each with its
start time on the left. No text on the card SHALL be cut off; long text wraps.

#### Scenario: Empty diary
- **WHEN** no entry exists
- **THEN** the screen shows an empty state with the add action

#### Scenario: Long place name
- **WHEN** a workout's place has a name longer than one line
- **THEN** the whole name is shown, wrapped onto the next lines

#### Scenario: Latest exercise first
- **WHEN** a workout has a bench press entry started at 16:00 and a row entry started at 16:38
- **THEN** the row entry is listed first with `16:38` on its left, then the bench press with `16:00`

### Requirement: Time since the last set
The system SHALL show, on the exercise screen and above the list on the Workouts
screen, the time elapsed since the latest set time of the profile across all live
entries, updated every second and formatted as minutes and seconds (`1:12`), or as
hours, minutes and seconds from one hour on (`1:00:00`), with whole seconds rounded
down. The system SHALL hide it when no set has a time, when the latest set time is
later than now, or when more than 60 minutes have passed, the gap after which a new set
starts a new workout.

#### Scenario: Next exercise
- **WHEN** the last set of a bench press entry was saved at 16:06:00 and at 16:07:12 the user opens a new row entry with no sets
- **THEN** the exercise screen of the row entry shows `rest 1:12`

#### Scenario: Picking the next exercise
- **WHEN** the last set was saved at 16:06:00 and at 16:07:12 the user is on the Workouts screen
- **THEN** the Workouts screen shows `since last set 1:12`

#### Scenario: New set restarts the count
- **WHEN** the user saves a set while the stopwatch shows `2:40`
- **THEN** the stopwatch shows `0:00` and counts on from there

#### Scenario: Workout over
- **WHEN** the last set was saved at 16:06:00 and it is 17:06:01
- **THEN** neither screen shows the stopwatch

#### Scenario: Exactly the gap
- **WHEN** the last set was saved at 16:06:00 and it is 17:06:00
- **THEN** the stopwatch shows `1:00:00`

#### Scenario: Set time in the future
- **WHEN** the user edits the latest set time to 18:00 and it is 17:00
- **THEN** neither screen shows the stopwatch until 18:00
