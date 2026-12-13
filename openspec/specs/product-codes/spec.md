# product-codes Specification

## Purpose
Let the user give a product a short numeric code and pick the product by typing that code
on the calculator keypad, so logging a weighed portion needs no search in the product list.
## Requirements
### Requirement: Product code
A product SHALL have an optional numeric code from 1 to 9999, set in the product form.
The form SHALL suggest the next free code of the profile and SHALL let the user change
or clear the code later. Existing products SHALL get no code.

#### Scenario: Suggesting a code
- **WHEN** the profile's highest code is 17 and the user opens the form of a product without a code
- **THEN** the Code field is empty with the hint "Next free: 18"

#### Scenario: Clearing a code
- **WHEN** the user clears the Code field of product #17 and saves
- **THEN** the product has no code and 17 is free

### Requirement: Unique code per profile
The product form SHALL refuse to save a code that another product of the same profile
has.

#### Scenario: Code taken
- **WHEN** "Cocoa" has code 17 and the user saves "Oats" with code 17
- **THEN** the form shows "Code 17 is used by Cocoa" and does not save

### Requirement: Code survives sync and export
The code SHALL be synced, exported and imported with the product. An export without
codes SHALL import with no codes.

#### Scenario: Another device
- **WHEN** the user gives "Cocoa" code 17 and the phone syncs
- **THEN** "Cocoa" has code 17 on the other device

### Requirement: Code in the product list
The product list SHALL show `#<code>` before the title of a product that has a code.

#### Scenario: Listed product
- **WHEN** "Cocoa" has code 17
- **THEN** the list shows "#17 Cocoa"

### Requirement: Picking a product by code
`CalorieCalculatorSheet` opened from "+" on the dashboard SHALL show an "ID" field in
the "Enter calories" and "From macros" modes, filled only from the calculator keypad.
The field SHALL match as the user types. A single match SHALL show the product's title
and fill the per-100 g fields from it. No match or several matches SHALL fill nothing
and SHALL say why.

#### Scenario: One match
- **WHEN** the user types 17 and "Cocoa" (228 kcal per 100 g) has code 17
- **THEN** "Cocoa" is shown under the field and Calories shows 228

#### Scenario: No match
- **WHEN** the user types 99 and no product has code 99
- **THEN** the sheet shows "No product #99" and no field changes

#### Scenario: Duplicate code after sync
- **WHEN** "Cocoa" and "Oats" both have code 17 and the user types 17
- **THEN** the sheet shows "#17: Cocoa, Oats — change one of the codes" and no field changes

#### Scenario: Other callers
- **WHEN** the calculator is opened from meal cooking or record edit
- **THEN** no ID field is shown

### Requirement: Saving a picked product
OK with a picked product SHALL save the record as picking the product from the list
does: linked to the product, described by its title, with its cost, and counted in its
usage. Typing in a per-100 g field after the pick SHALL clear the ID and the link.

#### Scenario: Saving
- **WHEN** "Cocoa" is picked by code with a weight of 12.3 g and the user presses OK
- **THEN** a record "Cocoa" of 12.3 g is saved with `productId` set, Cocoa's cost for 12.3 g, and Cocoa's uses count increased by 1

#### Scenario: Editing after the pick
- **WHEN** "Cocoa" is picked by code and the user types 300 in Calories
- **THEN** the ID field is cleared and OK saves a record without `productId`
