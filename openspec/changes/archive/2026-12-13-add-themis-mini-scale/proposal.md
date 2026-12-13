## Why

Typing a weight for every product is the slowest part of logging. The user reads it off
a kitchen scale and retypes it. BOOKOO publishes an open Bluetooth protocol for the
Themis Mini, so the app can take the weight directly and tare the scale.

The user weighs in two ways, and both must work:

- adding: a bowl is on the scale, food goes in, the reading is positive;
- taking out: a package is on the scale, food is poured out of it, the reading is
  negative.

## What Changes

- Pair one BOOKOO Themis Mini with the phone from a new "Scale" screen.
- Every sheet that takes the weight of food follows the live weight while it is open:
  - `CalorieCalculatorSheet` in the "Enter calories" and "From macros" modes;
  - `ProductWeightInputSheet`, opened after picking a product from a list;
  - `ProportionalEditBottomSheet`, the "Adjust Weight" sheet of a record.
- The Weight field takes the absolute value of the reading. The sign is shown next to
  the field, so the user sees whether food was added or taken out.
- A Tare button in those sheets zeroes the scale with food left on it.
- After OK, the app tares the scale by itself in `CalorieCalculatorSheet` and
  `ProductWeightInputSheet`, so the next portion poured from the same package starts at
  zero. "Adjust Weight" does not tare: a whole portion is on the scale there.
- Manual keypad input in the Weight field always wins over the scale, and without a
  scale every sheet behaves as it does today.
- New Android Bluetooth permissions and the `universal_ble` dependency.

## Capabilities

### New Capabilities

- `kitchen-scale`: pairing, live weight in the three sheets, both signs, tare, and
  behaviour when the scale is absent.

### Modified Capabilities

None.

## Impact

- `packages/core/lib/features/scale/`: packet parser, reading model, stability detector,
  connection interface. No Flutter imports.
- `lib/features/scale/`: Bluetooth implementation and pairing screen.
- `lib/common/widgets/calculator/calorie_calculator_sheet.dart`,
  `lib/common/widgets/nutrition_calculator_widget.dart`,
  `lib/common/widgets/calculator/product_weight_input_sheet.dart`,
  `lib/features/calorie_tracking/ui/proportional_edit_bottom_sheet.dart`.
- A shared scale weight controller and status row under `lib/common/widgets/scale/`.
- `lib/common/service_registry.dart`, `lib/features/dashboard/ui/app_bar.dart`,
  `analysis_options.yaml`, `android/app/src/main/AndroidManifest.xml`, `pubspec.yaml`.
- No migration, no sync change, no API change. Android only.
- Needs a physical scale: group 0 of the tasks blocks the rest.
- `add-cardputer-remote` builds on the connection interface added here.
