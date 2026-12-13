## 0. Spike on a real scale (blocks everything below)

- [x] 0.1 Confirm with nRF Connect the service UUID and that weight streams with the BOOKOO app disconnected (firmware version still unknown)
- [x] 0.2 Record real frames for 0 g, a positive and a negative weight, confirming the sign byte's encoding (update rate moved to 2.3)
- [x] 0.3 Test the tare command with an object left on the scale (default mode only; other modes moved to 5.4)
- [x] 0.4 Check whether the scale still powers off by itself while connected and idle (checked in 5.4: it does, after ~12.5 min)
- [x] 0.5 Update design.md with the findings

## 1. Core

- [x] 1.1 Add `parseBookooFrame` (signed) and `bookooTareCommand`, tested on the recorded frames in design.md for every "Frame parsing" scenario
- [x] 1.2 Add `ScaleReading`, `ScaleStatus`, `TareOutcome` and `ScaleConnectionInterface`
- [x] 1.3 Add `StableWeightDetector` with tests for settling, stability and a change after stability

## 2. Bluetooth

- [x] 2.1 Add `universal_ble`, and the Android permissions from design.md
- [x] 2.2 Add `lib/features/scale/` with a `scale_isolation` rule in `analysis_options.yaml`
- [x] 2.3 Implement `BookooScaleConnection`: scan, connect, notifications, tare with the stale-reading guard, and open/close on app foreground/background, tested with a fake Bluetooth layer; the update rate was not measured, see design.md
- [x] 2.4 Register the interface in `service_registry.dart`
- [x] 2.5 Add `ScalePairingScreen` with scan, pick, forget and the hint to disconnect the BOOKOO app, and its entry in the app menu

## 3. Shared weighing UI

- [x] 3.1 Add `ScaleWeightController` in `lib/common/widgets/scale/`: absolute value, sign, zero rule, settling mark, manual-wins switch, OK-wait for a stable reading, tare after OK
- [x] 3.2 Add `ScaleStatusRow`: status, signed reading, Tare button; hidden when no scale is paired
- [x] 3.3 Unit-test the controller with a fake connection for "Live weight in both directions", "Saving a weight from the scale", "Manual input wins" and "Tare after OK"

## 4. Sheets

- [x] 4.1 `CalorieCalculatorSheet` / `NutritionCalculatorWidget`: controller and row in the nutrition modes only, tare after OK
- [x] 4.2 `ProductWeightInputSheet`: controller and row, tare after OK
- [x] 4.3 `ProportionalEditBottomSheet`: controller and row, no tare after OK
- [x] 4.4 Widget tests with a fake connection for "Sheets that follow the scale", "Tare from the sheet" and "Works without a scale" in each sheet

## 5. Verification

- [x] 5.1 `cd packages/core && dart test`
- [x] 5.2 `flutter test`, `flutter analyze` and `make arch`
- [x] 5.3 Run the `review-ui` skill on the changed widgets
- [x] 5.4 Build the APK and check on a phone with the real scale: pairing; food taken out of a package with tare after OK; a second portion without tapping Tare; "Adjust Weight" without tare; the scale switched off mid-weighing; the scale's auto power-off while connected (tare in other scale modes and the update rate not checked, see design.md)
