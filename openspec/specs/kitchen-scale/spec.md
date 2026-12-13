# kitchen-scale Specification

## Purpose
Take the weight of food from a paired BOOKOO Themis Mini scale in every sheet with a food
Weight field, for food added to the scale and food taken off it, and tare the scale from
the app, while every sheet keeps working by hand without a scale.
## Requirements
### Requirement: Scale pairing
The app SHALL let the user scan for a BOOKOO Themis Mini, pair one, and forget it, on a
"Scale" screen reached from the app menu. The pairing SHALL be stored on the device and
SHALL NOT be synced. Bluetooth permissions SHALL be requested only on this screen.

#### Scenario: Pairing a scale
- **WHEN** the user turns the scale on, opens the Scale screen and picks it
- **THEN** the scale is remembered across app restarts

#### Scenario: Forgetting a scale
- **WHEN** the user forgets the paired scale
- **THEN** every weighing sheet behaves as if no scale was ever paired

### Requirement: Frame parsing
The app SHALL accept a weight only from a 20-byte frame with product `03`, type `0B` and
a valid XOR checksum, SHALL read the weight as grams x 100, and SHALL keep its sign.

#### Scenario: Valid positive frame
- **WHEN** a valid frame carries the raw weight 18240 with a positive sign
- **THEN** the reading is 182.4 g

#### Scenario: Valid negative frame
- **WHEN** a valid frame carries the raw weight 1230 with a negative sign
- **THEN** the reading is -12.3 g

#### Scenario: Bad checksum
- **WHEN** a frame's checksum does not match
- **THEN** the frame is ignored

#### Scenario: Other frame type
- **WHEN** a frame has a type other than `0B`
- **THEN** the frame is ignored

### Requirement: Sheets that follow the scale
`CalorieCalculatorSheet` in the "Enter calories" and "From macros" modes,
`ProductWeightInputSheet` and `ProportionalEditBottomSheet` SHALL each show the scale
status and the signed reading next to the Weight field while a scale is paired. The
"Quick add" mode SHALL NOT show them.

#### Scenario: Calculator in a nutrition mode
- **WHEN** the user opens `CalorieCalculatorSheet` in "Enter calories" with the scale connected
- **THEN** the scale status and signed reading appear next to the Weight field

#### Scenario: Calculator in Quick add
- **WHEN** the user opens `CalorieCalculatorSheet` in "Quick add"
- **THEN** no scale status is shown

#### Scenario: Adjust Weight
- **WHEN** the user opens "Adjust Weight" on a record with the scale connected
- **THEN** the sheet follows the scale like the other two

### Requirement: Live weight in both directions
While a sheet follows the scale, its Weight field SHALL show the absolute value of the
reading, rounded to 0.1 g, and calories and macros SHALL update with it. A reading
within 0.1 g of zero SHALL leave the field unchanged. An unstable reading SHALL be
marked as settling.

#### Scenario: Food added to the scale
- **WHEN** the scale was tared with a bowl on it and the user adds food until it reads +45.0 g
- **THEN** the Weight field shows 45.0 and the row shows +45.0

#### Scenario: Food taken off the scale
- **WHEN** the scale was tared with a package on it and the user pours food out until it reads -12.3 g
- **THEN** the Weight field shows 12.3 and the row shows -12.3

#### Scenario: Nothing on the scale
- **WHEN** the Weight field shows 45.0 from the scale and the reading returns to 0.0 g
- **THEN** the Weight field still shows 45.0

#### Scenario: Scale turned on after opening
- **WHEN** a sheet is open and the user turns the scale on
- **THEN** the sheet starts following it without being reopened

### Requirement: Saving a weight from the scale
When the Weight field follows the scale, OK SHALL save a stable reading. If the reading
is not stable, OK SHALL wait up to 3 seconds for one; if none comes, nothing SHALL be
saved and the sheet SHALL say "Weight has not settled". A weight typed by hand SHALL be
saved at once.

#### Scenario: Stable weight
- **WHEN** the reading is stable at -12.3 g and the user presses OK
- **THEN** the record is saved through the sheet's existing path with 12.3 g

#### Scenario: Weight still moving
- **WHEN** the user presses OK while food is still being poured and the reading does not settle within 3 seconds
- **THEN** no record is saved and the sheet stays open with "Weight has not settled"

### Requirement: Manual input wins
The first keypad press while the Weight field is selected SHALL stop that sheet
following the scale. A typed weight SHALL NOT be overwritten by a reading. Keypad input
in other fields SHALL NOT stop following.

#### Scenario: Typing over the scale
- **WHEN** the scale reports 182.4 g and the user types 150 in the Weight field
- **THEN** the field stays at 150 while new readings arrive

#### Scenario: Typing calories
- **WHEN** the sheet follows the scale and the user types in the Calories field
- **THEN** the Weight field keeps following the scale

### Requirement: Tare from the sheet
A sheet that follows the scale SHALL offer a Tare button, enabled only while connected.
It SHALL send the tare command once the reading is stable, or after 3 seconds. After
the command, readings SHALL be ignored until one is within 1 g of zero or 3 seconds pass.

#### Scenario: Taring with a package on the scale
- **WHEN** a package stands on the scale and the user taps Tare
- **THEN** the scale reads 0.0 g with the package still on it

#### Scenario: Stale packet after tare
- **WHEN** a frame with the old weight arrives right after the tare command
- **THEN** it does not fill the Weight field

### Requirement: Tare after OK
After OK saves a weight that came from the scale, `CalorieCalculatorSheet` and
`ProductWeightInputSheet` SHALL tare the scale as the Tare button does.
`ProportionalEditBottomSheet` SHALL NOT. A weight typed by hand SHALL NOT trigger a
tare. If the tare cannot run within 3 seconds, the app SHALL say "Scale not tared".

#### Scenario: Two portions from one package
- **WHEN** the user saves 12.3 g poured out of a package and then pours out 8.0 g more
- **THEN** the next sheet shows 8.0 without the user tapping Tare

#### Scenario: Adjust Weight
- **WHEN** the user saves a new weight in "Adjust Weight" from a plate on the scale
- **THEN** the scale is not tared

#### Scenario: Typed weight
- **WHEN** the user types 150 and presses OK in `ProductWeightInputSheet`
- **THEN** the scale is not tared

### Requirement: Connection while the app is open
The app SHALL keep the connection to the paired scale, or keep searching for it, while
the app is in the foreground, and SHALL close it when the app goes to the background.

#### Scenario: Next product
- **WHEN** the user saves a product and opens the next sheet
- **THEN** the sheet shows live weight without reconnecting

#### Scenario: App sent to the background
- **WHEN** the user leaves the app
- **THEN** the connection closes

### Requirement: Works without a scale
Every weighing sheet SHALL accept manual input as it does today, with no prompt that
blocks it, when no scale is paired, Bluetooth is off, permission is denied or the scale
is not found.

#### Scenario: No paired scale
- **WHEN** no scale is paired
- **THEN** the sheets show no scale status and no Tare button

#### Scenario: Connection lost
- **WHEN** the scale switches off while a sheet is open
- **THEN** the last weight stays in the field and the keypad and OK keep working
