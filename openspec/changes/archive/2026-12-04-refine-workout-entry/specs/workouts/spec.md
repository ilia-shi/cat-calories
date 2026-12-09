## MODIFIED Requirements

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
