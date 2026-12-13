## 0. Spike (blocks everything below)

- [ ] 0.1 Create `devices/cardputer/` with PlatformIO, `M5Unified`, `M5Cardputer` and `NimBLE-Arduino`; flash a hello-world on the Cardputer ADV that reads keys, draws text and beeps; start it from M5Launcher
- [ ] 0.2 Add a GATT peripheral with passkey bonding; pair it with the Honor phone through nRF Connect
- [ ] 0.3 From a throwaway Flutter page, connect the scale and the Cardputer at the same time with `universal_ble`, and measure the delay from a phone write to the Cardputer's screen and from a Cardputer notify to the phone
- [ ] 0.4 Update design.md with the findings, including the negotiated MTU

## 1. Protocol

- [ ] 1.1 Write `devices/cardputer/PROTOCOL.md` and `devices/cardputer/test/vectors.json` from design.md
- [ ] 1.2 Add encode/decode in `packages/core/lib/features/cardputer/`, with tests that read `vectors.json`
- [ ] 1.3 Add `protocol.{h,cpp}` in the firmware, with `pio test -e native` tests that read `vectors.json`

## 2. Weighing targets (core and app)

- [ ] 2.1 Add `WeighingTarget`, `WeighingSnapshot`, `WeighingOutcome` and `WeighingTargetRegistry` in `packages/core/lib/features/weighing/`, with tests for register, replace, unregister and the launcher
- [ ] 2.2 Register the registry in `service_registry.dart`
- [ ] 2.3 Make `ScaleWeightController` register its sheet as a target; implement `enterCode`, `confirm` (through the sheet's own OK, with a shared once-only guard) and `tare` for the three sheets
- [ ] 2.4 Set the launcher from `features/dashboard` while the home screen is the top route, opening the calculator from "+" with the code
- [ ] 2.5 Widget-test each sheet as a target with a fake registry client: code, confirm, tare and every refusal in "Code from the Cardputer", "Code with no sheet open" and "Confirm from the Cardputer"

## 3. App link

- [ ] 3.1 Add `lib/features/cardputer/` with a `cardputer_isolation` rule in `analysis_options.yaml`
- [ ] 3.2 Implement `CardputerLink`: scan, connect, MTU, foreground/background lifetime, `events` → registry, registry → `state` (on change, at most 5 per second), outcomes → `result`, and the 16-`rid` memory; tested with a fake Bluetooth layer
- [ ] 3.3 Add `CardputerPairingScreen` with scan, pick, bond and forget, and its entry in the app menu

## 4. Firmware

- [ ] 4.1 `ble_link`: advertising, encrypted characteristics, bonding with the passkey on screen, reconnect, resend of an unanswered command with the same `rid`
- [ ] 4.2 `screens`: Disconnected, Ready, Result, as sketched in design.md
- [ ] 4.3 `keys`: digits, Backspace, Enter (code or confirm), `T`, Esc
- [ ] 4.4 `sounds`: success and refusal
- [ ] 4.5 `devices/cardputer/README.md`: build, flash, add to M5Launcher, pair

## 5. Verification

- [ ] 5.1 `cd packages/core && dart test`
- [ ] 5.2 `flutter test`, `flutter analyze` and `make arch`
- [ ] 5.3 `cd devices/cardputer && pio test -e native && pio run`
- [ ] 5.4 Run the `review-ui` skill on the pairing screen
- [ ] 5.5 On the phone with the scale and the Cardputer: pour cocoa out of a package and log it by code and Enter from the dashboard; log a product picked from the list with Enter on the Cardputer; adjust a plate's weight with Enter; press OK on the phone and Enter on the Cardputer for the same sheet; switch the app to the background mid-weighing
