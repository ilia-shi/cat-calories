## Context

Three sheets take the weight of food, and each already turns a typed weight into
calories and macros:

| Sheet | Opened from | Weight field |
|---|---|---|
| `CalorieCalculatorSheet` (modes "Enter calories", "From macros") | "+" on the dashboard, meal cooking, record edit | `NutritionField.weight` in `NutritionCalculatorWidget` |
| `ProductWeightInputSheet` | a product picked from a list | its single weight field |
| `ProportionalEditBottomSheet` | "Adjust Weight" on a record | its weight field |

The "Quick add" mode of `CalorieCalculatorSheet` has no weight and is not touched.
`day_metric_input_sheet.dart` is not food and is not touched.

The [BOOKOO Mini protocol](https://github.com/BooKooCode/OpenSource/blob/main/bookoo_mini_scale/protocols.md)
is published under MIT:

- service `0x0FFE`, weight notifications on `0xFF11`, commands on `0xFF12`;
- a 20-byte frame of product `03`, type `0B`, a 24-bit timestamp in ms, unit, weight
  sign, 24-bit weight in grams x 100 big-endian, flow rate, battery, standby time,
  buzzer, smoothing, reserved, XOR checksum;
- tare is `03 0A 01 00 00 08`.

The firmware is proprietary, and no custom firmware was found. No stable flag exists.
The Mini holds 1000 g on an 80 x 80 mm platform, and one device connects at a time.

### Spike findings (2026-12-13, nRF Connect on the Honor Magic 8 Pro)

- The scale advertises as `BOOKOO_SC <serial>`. Services use 16-bit UUIDs on the
  Bluetooth base: service `0x0FFE` (`00000FFE-0000-1000-8000-00805F9B34FB`),
  characteristics `0xFF11` and `0xFF12`, both NOTIFY, READ, WRITE. There is also a
  Nordic Secure DFU service `0xFE59`, unused here.
- Notifications on `0xFF11` stream without bonding and without the BOOKOO app.
- The weight sign byte (offset 6) and the flow sign byte (offset 10) are ASCII: `0x2B`
  (`+`) and `0x2D` (`-`). Zero is sent as `+`.
- Field offsets match the protocol document: 0 product, 1 type, 2–4 timer ms, 5 unit,
  6 weight sign, 7–9 weight x 100, 10 flow sign, 11–12 flow x 100, 13 battery %, 14–15
  standby time (unit unknown, observed 150), 16 buzzer, 17 flow smoothing, 18 reserved,
  19 XOR of bytes 0–18.
- The weight bytes stay constant while an object rests on the scale; the flow rate keeps
  changing between 0.00 and 0.03 g/s, which is why the raw value never looks still. The
  same object read 39.40 g on both placements.
- Writing `03 0A 01 00 00 08` to `0xFF12` with an object on the scale zeroes the
  display. Tare works without bonding.

Recorded frames (test data for `parseBookooFrame`):

| Situation | Frame | Weight |
|---|---|---|
| empty, just on | `03 0B 00 00 00 01 2B 00 00 00 2B 00 00 3C 00 96 01 00 00 A2` | +0.00 g |
| object placed | `03 0B 00 00 00 01 2B 00 0F 64 2B 00 01 3C 00 96 01 00 00 C8` | +39.40 g |
| object removed | `03 0B 00 00 00 01 2B 00 00 00 2B 00 03 3C 00 96 01 00 00 A1` | +0.00 g |
| object placed again | `03 0B 00 00 00 01 2B 00 0F 64 2B 00 02 3C 00 96 01 00 00 CB` | +39.40 g |
| after tare on the scale | `03 0B 00 00 00 01 2B 00 00 00 2B 00 01 3C 00 96 01 00 00 A3` | +0.00 g |
| negative | `03 0B 00 00 00 01 2D 00 05 D2 2D 00 02 3C 00 96 01 00 00 77` | −14.90 g |

Checked on a Honor Magic 6 Pro (Android 17) with the app (2026-12-13): live weight in
both signs, tare from the sheet, tare after OK, no tare in "Adjust Weight", and the last
weight kept when the scale is switched off. With the app connected and idle, the scale
still powered itself off after about 12.5 minutes (the scale ended the link,
Bluetooth reason 21), so holding the connection does not keep it awake.

Not measured: the update rate (Honor phones do not pass app logs to logcat, and the
stability detector works on frame timestamps, so the rate is not needed), the firmware
version, and tare in scale modes other than the default.

## Goals / Non-Goals

**Goals:**
- Live weight in all three sheets, for food added to the scale and for food taken off
  it.
- Tare from the sheet, and automatic tare after OK where the next portion is likely to
  come from the same package.
- No change when no scale is paired.
- A parser testable without a scale.

**Non-Goals:**
- Other scales, or more than one paired scale.
- Choosing the product from the scale side. Product codes are `add-product-codes`, the
  Cardputer is `add-cardputer-remote`.
- Keeping the connection while the app is in the background.
- Powering the scale off or resetting its sleep timer. Those commands need firmware
  v1.4.2, whose release is unconfirmed.
- iOS, desktop and web Bluetooth.
- Storing whether a weight came from the scale.

## Decisions

### `universal_ble` as the Bluetooth library

It is BSD-3-Clause and supports Android. `flutter_blue_plus` is the better known option,
but its current license requires a paid license for commercial use, including for
individuals. `flutter_reactive_ble` was not evaluated.

Pinned to 2.0.1: from 2.0.2 the plugin relies on Android Gradle Plugin 9's built-in
Kotlin and fails to build with this project's AGP 8.6 ("Could not find method
kotlin()"). Lift the pin together with an AGP 9 upgrade.

### Parser and interface in core

`packages/core/lib/features/scale/domain/`:

```
ScaleReading { double grams /* signed */, bool isStable }
parseBookooFrame(List<int> bytes) → double? grams   // signed
bookooTareCommand
StableWeightDetector
enum ScaleStatus { notPaired, searching, connected, notFound }
abstract interface class ScaleConnectionInterface {
  ScaleStatus get status; Stream<ScaleStatus> statusChanges;
  ScaleReading? get lastReading; Stream<ScaleReading> readings;
  Future<TareOutcome> tare();          // waits for a stable reading, then writes
}
```

`parseBookooFrame` returns null for a wrong length, a wrong header or a bad checksum,
so a corrupt packet can never become a weight. It keeps the sign; only the sheets take
the absolute value.

`lib/features/scale/` holds `BookooScaleConnection` and the pairing screen, with its own
`scale_isolation` rule. The sheets live in `common/widgets` and `features/calorie_tracking`,
so none of them may import `features/scale`. They reach it through the core interface,
registered in `service_registry.dart`.

### One controller for the three sheets

`ScaleWeightController` in `lib/common/widgets/scale/` takes a
`ScaleConnectionInterface?` and exposes the weight to put in the field, the sign, the
settling mark and whether the field still follows the scale. `ScaleStatusRow` shows the
status, the signed reading and the Tare button. Each sheet creates the controller and
places the row next to its Weight field, so the rules below are written once.

Each sheet takes the connection as an optional constructor argument defaulting to the
locator, so widget tests can pass a fake.

### Absolute value, sign shown

The Weight field gets `|reading|`, rounded to 0.1 g, as the scale resolves 0.1 g. The
row shows the signed reading, e.g. `⚖ −12.3`. A reading within 0.1 g of zero leaves the
field unchanged, so a field filled from the scale does not drop to 0 when the food is
lifted.

The sheet takes the current reading as soon as it opens, even if it was left over from
an earlier weighing. The exception is `CalorieCalculatorSheet` opened to edit a record
(with an initial weight): it keeps the stored weight and follows only readings that
arrive after it opened, so opening an edit never overwrites the record with whatever
stands on the scale. Taring before adding or taking out food is the user's habit, the
same as on any kitchen scale; the reading on the scale's own display always matches the
sign shown in the row.

### Stability is decided in the app

The protocol has no stable flag. `StableWeightDetector` calls a reading stable when it
stayed within 0.3 g for 1 second. The spike showed the weight bytes do not jitter at
rest, so these numbers are safe defaults. The scale's own flow rate (near 0 g/s at
rest) is a candidate second signal; whether to use it is decided when the update rate
is known.

### OK while the weight is settling

When the Weight field follows the scale and the reading is not stable, OK waits up to
3 seconds for a stable reading and saves that reading. If none comes, nothing is saved
and the sheet says "Weight has not settled". A weight typed by hand is saved at once.

### Manual input wins

The first keypad press while the Weight field is selected stops that sheet following
the scale. Input in other fields does not. A typed weight is never overwritten.

### Tare

The Tare button is enabled only while connected. It waits for a stable reading, up to
3 seconds, and then writes the command even if none came (`tare()`); the tare after OK
uses `tare(requireStable: true)` and is skipped instead. After writing, readings are ignored until one
is within 1 g of zero or 3 seconds pass, so a packet sent before the tare cannot show
the previous weight.

### Tare after OK

After OK in `CalorieCalculatorSheet` and `ProductWeightInputSheet`, if the saved weight
came from the scale, the app runs the same tare in the background. If no stable reading
comes within 3 seconds, the tare is skipped and a snackbar says "Scale not tared".

`ProportionalEditBottomSheet` does not tare after OK. A whole portion stands on the scale
there; taring with it on would make the scale read the portion's weight as negative once
it is lifted, and the next sheet would take that number.

Weights typed by hand never trigger a tare.

### Connection lifetime

The connection is opened while the app is in the foreground (`AppLifecycleState.resumed`)
and a scale is paired, and closed when the app goes to the background
(`lib/main.dart` calls `start`/`stop`). While open and not connected, the app retries a
direct connect to the stored address every 3 seconds (10-second connect timeout) instead
of scanning, so turning the scale on later still connects without a scan running all
the time. Status is "Searching" for the first attempt and "Not found" after a failed
one until a connect succeeds.
The scale's auto power-off works as usual while the app is in the background.

This replaces the earlier "open with the sheet, close 60 s after the last one" rule:
`add-cardputer-remote` needs the scale ready before any sheet is open.

### Pairing

A "Scale" entry in the app menu opens `ScalePairingScreen`: scan, pick, forget. The id
and name live in `SharedPreferences`, per device, because a Bluetooth id means nothing on
another device. Permissions are requested only here.

### Android

`BLUETOOTH_SCAN` with `neverForLocation`, `BLUETOOTH_CONNECT`, and for Android 11 and
below `BLUETOOTH`, `BLUETOOTH_ADMIN` and `ACCESS_FINE_LOCATION` with `maxSdkVersion 30`.

## Risks / Trade-offs

- [The 1000 g limit includes the container or package] → Documented; for a heavy
  package, pour into a light bowl on the scale instead.
- [A leftover reading fills the field when a sheet opens] → The signed reading is shown
  next to the field, and the Tare button is right there.
- [Firmware is closed and can change] → Tests on recorded frames; a checksum failure
  leaves the sheets working by hand.
- [The BOOKOO app holds the connection] → The status reads "Not found"; the pairing
  screen says to disconnect that app.
- [Scale mode can auto-tare] → Tare was tested in the default mode only; if another
  mode misbehaves, name the mode to use on the pairing screen.
- [`universal_ble` reliability on real phones is unproven here] → The interface keeps
  the library replaceable.
