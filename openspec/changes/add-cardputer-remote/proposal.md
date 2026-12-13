## Why

With the scale and product codes, logging still means picking up the phone to type the
code and press OK. An M5Stack Cardputer ADV next to the scale has a keyboard, a screen
and a speaker. If it can send the code and the OK to the open app and show what was
saved, the phone can stay on the table.

The Cardputer must stay a general-purpose device: this is one firmware among others,
started from M5Launcher.

## What Changes

- New firmware in `devices/cardputer/` (C++, PlatformIO) that makes the Cardputer a
  Bluetooth LE peripheral with its own GATT service.
- The app pairs one Cardputer from a new "Cardputer" screen and keeps the connection
  while the app is in the foreground, like the scale.
- The Cardputer sends three commands: a product code, confirm, tare.
- The app routes them to the open weighing sheet: `CalorieCalculatorSheet`,
  `ProductWeightInputSheet` or `ProportionalEditBottomSheet`.
  - A code fills the ID field of the calculator.
  - Confirm acts as OK in any of the three. OK on the phone and confirm on the
    Cardputer are equivalent; whichever comes first saves.
  - Tare acts as the sheet's Tare button.
- A code sent while no sheet is open, with the dashboard on screen, opens
  `CalorieCalculatorSheet` from "+" with that code.
- The app mirrors the open sheet to the Cardputer: product, weight with sign, settling
  mark, kcal and macros. After a save the Cardputer shows what was saved and beeps; on a
  refusal it shows why and beeps differently.

## Capabilities

### New Capabilities

- `cardputer-remote`: pairing, the GATT protocol, command routing to the open sheet,
  the mirror and the firmware's screens and keys.

### Modified Capabilities

None. It builds on `kitchen-scale` (in `openspec/specs/`) without changing its
requirements, and on `product-codes`, still in progress as `add-product-codes`, which
must be applied first.

## Impact

- `packages/core/lib/features/weighing/`: `WeighingTarget`, `WeighingTargetRegistry`,
  `WeighingSnapshot`; `packages/core/lib/features/cardputer/`: protocol encode/decode.
- `lib/features/cardputer/`: Bluetooth link and pairing screen, with a
  `cardputer_isolation` rule.
- The three weighing sheets register as `WeighingTarget` through `ScaleWeightController`
  from `add-themis-mini-scale`.
- `lib/features/dashboard/`: registers the launcher that opens the calculator with a
  code.
- `devices/cardputer/`: new PlatformIO project, `PROTOCOL.md`, shared test vectors.
- `lib/common/service_registry.dart`, the app menu, `analysis_options.yaml`.
- No migration, no sync change, no API change. Android only.
- Needs the Cardputer ADV and a phone: group 0 of the tasks blocks the rest.
