## ADDED Requirements

### Requirement: Cardputer pairing
The app SHALL let the user scan for a Cardputer running the Cat Calories firmware, pair
one with a passkey shown on the Cardputer, and forget it, on a "Cardputer" screen
reached from the app menu. The pairing SHALL be stored on the device and SHALL NOT be
synced. The Cardputer SHALL accept commands only over an encrypted, bonded link.

#### Scenario: Pairing
- **WHEN** the user picks the Cardputer on the Cardputer screen and enters the passkey it shows
- **THEN** the Cardputer is remembered across app restarts and shows the Ready screen

#### Scenario: Unpaired phone
- **WHEN** a phone that is not bonded connects and writes to the service
- **THEN** the Cardputer ignores the write

### Requirement: Connection while the app is open
The app SHALL keep the connection to the paired Cardputer, or keep searching for it,
while the app is in the foreground, and SHALL close it when the app goes to the
background. The Cardputer SHALL show "Phone not connected" while there is no connection.

#### Scenario: App sent to the background
- **WHEN** the user leaves the app
- **THEN** the Cardputer shows "Phone not connected"

### Requirement: Mirror of the open sheet
While a weighing sheet is open, the app SHALL send the Cardputer the sheet kind, the
picked product, the weight with its sign, whether it is settling, and the kcal and
macros, whenever they change and at most 5 times per second. With no sheet open, it
SHALL send that no sheet is open.

#### Scenario: Pouring cocoa
- **WHEN** the calculator is open with "Cocoa" picked and the scale reads -12.3 g, stable
- **THEN** the Cardputer shows "#17 Cocoa", "12.3 g (−12.3)" and Cocoa's kcal and macros for 12.3 g

### Requirement: Code from the Cardputer
Digits typed on the Cardputer followed by Enter SHALL send a product code. With
`CalorieCalculatorSheet` open, the code SHALL fill its ID field as typing it on the
phone does. With `ProductWeightInputSheet` or "Adjust Weight" open, the code SHALL be
refused.

#### Scenario: Calculator open
- **WHEN** the calculator from "+" is open and the user types 17 and Enter on the Cardputer
- **THEN** the ID field shows 17 and "Cocoa" is picked

#### Scenario: Unknown code
- **WHEN** the user sends 99 and no product has code 99
- **THEN** the Cardputer shows "No product #99" and plays the refusal sound

#### Scenario: Product sheet open
- **WHEN** `ProductWeightInputSheet` is open and the user sends a code
- **THEN** the Cardputer shows that a product is already chosen and the sheet does not change

### Requirement: Code with no sheet open
A code sent while no weighing sheet is open and the dashboard is on screen SHALL open
`CalorieCalculatorSheet` as "+" does, in "Enter calories" if the saved mode is "Quick
add", with the code in the ID field. Otherwise the code SHALL be refused with the
reason.

#### Scenario: Dashboard on screen
- **WHEN** the dashboard is on screen and the user sends 17
- **THEN** the calculator opens with "Cocoa" picked and the live weight, and nothing is saved yet

#### Scenario: Another screen
- **WHEN** the product form is on screen and the user sends 17
- **THEN** the Cardputer shows "Open the main screen" and nothing opens

#### Scenario: No waking period
- **WHEN** the dashboard is on screen with no active waking period and the user sends 17
- **THEN** the Cardputer shows "No active waking period" and nothing opens

### Requirement: Confirm from the Cardputer
Enter with an empty code buffer SHALL act as OK in the open weighing sheet, with the same
rules as OK on the phone. Whichever of the two comes first SHALL save; the other SHALL be
refused. After a save the Cardputer SHALL show the product, grams, kcal and macros saved
and play the success sound. After a refusal it SHALL show the reason and play the
refusal sound.

#### Scenario: Saving cocoa
- **WHEN** the calculator holds "Cocoa" and a stable -12.3 g and the user presses Enter on the Cardputer
- **THEN** the record is saved as OK on the phone would, the sheet closes, the scale is tared, and the Cardputer shows "Cocoa 12.3 g · 28 kcal" with the success sound

#### Scenario: Adjust Weight
- **WHEN** "Adjust Weight" is open with a plate reading 310.0 g and the user presses Enter on the Cardputer
- **THEN** the record's weight becomes 310.0 g and the scale is not tared

#### Scenario: Weight still moving
- **WHEN** the user presses Enter while the reading does not settle within 3 seconds
- **THEN** nothing is saved and the Cardputer shows "Weight has not settled"

#### Scenario: Both pressed
- **WHEN** the user presses OK on the phone and then Enter on the Cardputer for the same sheet
- **THEN** one record is saved and the Cardputer shows "No sheet open"

### Requirement: Tare from the Cardputer
`T` on the Cardputer SHALL act as the Tare button of the open weighing sheet, and SHALL
be refused with no sheet open or no connected scale.

#### Scenario: Taring a package
- **WHEN** a sheet is open, a package stands on the scale and the user presses `T`
- **THEN** the scale is tared as the sheet's Tare button does

### Requirement: No duplicate saves
Every command SHALL carry an id chosen by the Cardputer. The app SHALL answer a command
whose id it has seen among the last 16 with the stored result and SHALL NOT run it again.

#### Scenario: Resent after a reconnect
- **WHEN** the connection drops after a confirm was saved and the Cardputer resends the same confirm
- **THEN** no second record is saved and the Cardputer shows the first result
