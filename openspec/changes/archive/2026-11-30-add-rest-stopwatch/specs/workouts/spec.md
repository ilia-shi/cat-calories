## ADDED Requirements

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
