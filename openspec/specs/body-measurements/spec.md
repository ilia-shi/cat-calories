# body-measurements Specification

## Purpose
Record body weight and circumferences, one value per kind, side and day, and link each
circumference to the muscle groups under it.
## Requirements
### Requirement: Measurement kinds
The system SHALL record body weight in kg, waist, hips, chest, shoulders and neck in cm,
and upper arm, forearm, thigh and calf in cm for the left and right side separately,
each holding at most one value per profile, kind, side and day, with up to two decimals.

#### Scenario: Measuring twice a day
- **WHEN** the user saves waist 91.0 and later the same day waist 90.5
- **THEN** the day holds one waist value, 90.5

#### Scenario: Decimal weight
- **WHEN** the user saves body weight 75.85
- **THEN** the value is shown as `75.85 kg`

### Requirement: Entering measurements
The system SHALL offer a sheet listing every kind with its latest value as a hint, SHALL
save only the kinds the user filled in, and SHALL accept a note per value. It SHALL
reject a future day and a value of 0 or below.

#### Scenario: Partial measuring
- **WHEN** the user fills in only body weight and waist
- **THEN** two values are saved and the other kinds keep their earlier values

#### Scenario: Approximate value
- **WHEN** the user saves waist 91 with the note "approximately"
- **THEN** the value and the note are saved

### Requirement: Editing and clearing measurements
The system SHALL let the user change or clear a value of any day. A cleared value SHALL
disappear from charts and tables, and a later value for that kind, side and day SHALL
be saved again.

#### Scenario: Clearing a mistake
- **WHEN** the user clears the left upper arm value of a day
- **THEN** that day has no left upper arm value in the muscle detail

### Requirement: Link to muscle groups
The system SHALL link upper arm to biceps and triceps, forearm to forearm flexors and
extensors, chest to chest, lats and upper back, shoulders to front, side and rear delts,
neck to neck and traps, waist to abs and obliques, hips to glutes and abductors, thigh to
quads, hamstrings and adductors, and calf to calves. Body weight SHALL link to no muscle.

#### Scenario: Thigh shown for hamstrings
- **WHEN** the user opens the hamstrings detail
- **THEN** the thigh circumference per side is shown
