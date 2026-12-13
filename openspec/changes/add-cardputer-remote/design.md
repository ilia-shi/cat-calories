## Context

`add-themis-mini-scale` makes three sheets follow the scale through
`ScaleWeightController` and keeps the scale connected while the app is in the
foreground. `add-product-codes` adds the "ID" field to `CalorieCalculatorSheet` opened
from "+" on the dashboard (`CalorieInputBottomSheetV2`).

The M5Stack Cardputer ADV is an ESP32-S3 with a 56-key keyboard, a 240 x 135 screen, a
speaker, a battery and Bluetooth LE. M5Launcher can keep several firmwares on its SD
card and start one of them, so this firmware does not stop the Cardputer being used for
other things.

The user wants no background work for now: the app is open on the phone while weighing.

## Goals / Non-Goals

**Goals:**
- Send a code, confirm and tare from the Cardputer to the open app.
- Show on the Cardputer what the open sheet will save, and what was saved.
- Open the calculator with a code when no sheet is open and the dashboard is on screen.

**Non-Goals:**
- Working while the app is in the background or the phone is locked. That needs a
  foreground service and Companion Device Manager, a later change.
- Searching products by name on the Cardputer, or a list of recent products.
- Logging without the phone, through the server.
- More than one Cardputer, or a Cardputer without a phone.
- Power saving on the Cardputer beyond what M5Unified does by default.
- Undo from the Cardputer.

## Decisions

### Phone is central, Cardputer is peripheral

The phone already acts as central for the scale; Android holds several central
connections at once. The Cardputer advertises a custom 128-bit service and waits.
Android's peripheral mode is less reliable across phones, so the reverse was rejected.

### Pairing with a passkey

`CardputerPairingScreen` in `lib/features/cardputer/ui/` scans for the service UUID,
lets the user pick a Cardputer, and bonds. The Cardputer shows a 6-digit passkey and
Android asks for it. All characteristics require an encrypted link, so an unpaired
device nearby cannot send commands. The id and name live in `SharedPreferences`, as for
the scale.

### Connection lifetime

The same rule as the scale: connected, or scanning, while the app is in the foreground
and a Cardputer is paired; closed in the background.

### Protocol

JSON, UTF-8, one message per GATT value, with `"v":1`. The ATT MTU is requested at 247;
the phone shortens `title` so every message fits the negotiated MTU.

| Characteristic | Direction | Content |
|---|---|---|
| `events` | Cardputer → phone, notify | `{"v":1,"t":"code","n":17,"rid":"9f3a"}`, `{"v":1,"t":"confirm","rid":"…"}`, `{"v":1,"t":"tare","rid":"…"}` |
| `state` | phone → Cardputer, write without response | `{"v":1,"sheet":"calc","title":"Cocoa","g":12.3,"raw":-12.3,"stable":true,"kcal":28.0,"p":2.4,"f":1.8,"c":1.0,"scale":"connected"}` |
| `result` | phone → Cardputer, write with response | `{"v":1,"rid":"9f3a","ok":true,"title":"Cocoa","g":12.3,"kcal":28.0,"p":2.4,"f":1.8,"c":1.0}` or `{"v":1,"rid":"9f3a","ok":false,"err":"not_settled"}` |

`sheet` is one of `none`, `calc`, `product`, `adjust`. `scale` is one of `none`,
`searching`, `connected`, `not_found`.

`state` is written when it changes, at most 5 times per second. `rid` is 4 random hex
characters chosen by the Cardputer. The phone remembers the last 16 `rid`s and answers a
repeated one with the stored result, so a command resent after a reconnect never saves
twice.

Error codes:

| `err` | When |
|---|---|
| `no_sheet` | confirm or tare with no sheet open |
| `not_home` | code with no sheet open and the dashboard not on screen |
| `no_waking_period` | code with no sheet open and no active waking period |
| `code_not_here` | code while `ProductWeightInputSheet` or "Adjust Weight" is open |
| `unknown_code` | no product has this code |
| `duplicate_code` | several products have this code |
| `no_weight` | confirm with an empty or zero Weight field |
| `not_settled` | confirm while the reading did not settle within 3 seconds |
| `no_scale` | tare without a connected scale |
| `bad_message` | a message the phone cannot parse, or another `v` |

`devices/cardputer/PROTOCOL.md` is the contract. `devices/cardputer/test/vectors.json`
holds sample messages; the Dart tests in core and the firmware's native tests both read
it, so the two sides cannot drift.

### Weighing targets in core

`packages/core/lib/features/weighing/domain/`:

```
enum WeighingTargetKind { calculator, product, adjust }
class WeighingSnapshot { kind, String? title, double? grams, double? raw, bool stable,
                         double? kcal, protein, fat, carbs }
abstract interface class WeighingTarget {
  WeighingTargetKind get kind;
  Stream<WeighingSnapshot> get snapshots;
  Future<WeighingOutcome> enterCode(int code);
  Future<WeighingOutcome> confirm();       // the same path as OK
  Future<WeighingOutcome> tare();
}
class WeighingTargetRegistry {
  void register(WeighingTarget t); void unregister(WeighingTarget t);
  WeighingTarget? get current; Stream<WeighingTarget?> changes;
  set launcher(Future<WeighingOutcome> Function(int code)? f);
}
```

`ScaleWeightController` registers its sheet while the sheet is open, so each of the
three sheets becomes a target without importing `features/cardputer`. At most one
weighing sheet is open at a time; a second register replaces the first.

`WeighingOutcome` carries success with the saved values, or one of the error codes
above. `CardputerLink` in `lib/features/cardputer/` turns it into a `result` message.

### Confirm is OK

`confirm()` runs the sheet's own OK, with its rules from `add-themis-mini-scale`: wait up
to 3 seconds for a stable reading, save, tare after OK where the sheet does. OK on the
phone and confirm from the Cardputer share one guard, so a second press after the sheet
closed gets `no_sheet`.

### Code with no sheet open

`features/dashboard` sets `registry.launcher` while the home screen is the top route.
The launcher opens `CalorieCalculatorSheet` from "+", in "Enter calories" if the saved
mode is "Quick add", with the ID field set to the code. The Cardputer then shows the
product and the weight, and a second Enter confirms. Without a launcher the code gets
`not_home`; with no active waking period it gets `no_waking_period`.

`features/cardputer` never imports `features/dashboard`; both talk through the core
registry.

### Firmware

`devices/cardputer/`, PlatformIO, Arduino framework, `M5Unified` and `M5Cardputer` for
the screen, keyboard and speaker, `NimBLE-Arduino` for the peripheral. The build output
is a single `.bin` that M5Launcher can start.

```
src/
  main.cpp
  protocol.{h,cpp}     // encode/decode, no Arduino includes, tested natively
  ble_link.{h,cpp}     // GATT service, bonding, reconnect
  screens.{h,cpp}      // Disconnected, Ready, Result
  keys.{h,cpp}         // key → action
  sounds.{h,cpp}
test/test_protocol/    // pio test -e native, reads test/vectors.json
```

Screens:

```
 Disconnected                Ready (sheet open)              Result
┌──────────────────────┐    ┌──────────────────────┐        ┌──────────────────────┐
│ Phone not connected  │    │ #17 Cocoa            │        │ ✓ Cocoa              │
│ Open Cat Calories    │    │ 12.3 g  (−12.3) ≈    │        │ 12.3 g · 28 kcal     │
│                      │    │ 28 kcal P2.4 F1.8 C1 │        │ P 2.4  F 1.8  C 1.0  │
│ Passkey: 123456      │    │ ID: 17_   Enter=OK   │        │                      │
└──────────────────────┘    └──────────────────────┘        └──────────────────────┘
```

Result stays for 2 seconds, then the Ready screen returns. The passkey line shows only
during bonding.

Keys:

| Key | Action |
|---|---|
| `0`–`9` | add a digit to the code buffer (up to 4) |
| Backspace | remove the last digit |
| Enter, buffer not empty | send `code`, clear the buffer |
| Enter, buffer empty | send `confirm` |
| `T` | send `tare` |
| Esc (`` ` ``) | clear the buffer |

The user's first sketch had `Ctrl+A` to open the code field. Typing a digit opens it
directly, one key less.

Sounds: one short high tone on success, two low tones on a refusal.

## Risks / Trade-offs

- [M5Cardputer library support for the ADV's keyboard controller and audio codec] → The
  spike builds a hello-world that reads keys and beeps before anything else.
- [Two central connections on the Honor phone at once] → The spike connects the scale
  and the Cardputer together and measures notification delay.
- [MagicOS kills the app in the background] → Out of scope: the app is open while
  weighing. The Cardputer shows "Phone not connected" instead of hanging.
- [A command lost in a disconnect] → The Cardputer resends with the same `rid` after
  reconnecting; the phone answers from its `rid` memory.
- [The sheet changes between what the Cardputer showed and the confirm] → Confirm saves
  what the sheet holds at that moment, and the `result` shows exactly what was saved.
- [Protocol drift between Dart and C++] → One `PROTOCOL.md` and one `vectors.json`, read
  by both test suites.
