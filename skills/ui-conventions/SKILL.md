---
name: ui-conventions
description: Visual consistency and structure rules for building or editing Flutter UI in the Cat Calories app. Use whenever creating or changing a widget, card, sheet, button, navigation bar, or any visual component. Covers reusing the shared widget catalogue (AppCard, MacroBadges, ErrorDisplay, calculator sheets, etc.), using squircles (ContinuousRectangleBorder) instead of rounded-rectangle corners on rectangular shapes, checking spacing/curvature symmetry, keeping widgets small (~200-line cap, split into sub-widget classes), never drawing under the status bar (sheets only via AppBottomSheet.show), form fields with labels above them (LabeledField, FieldGrid), and long text that wraps instead of being cut to an ellipsis. Do NOT use for non-visual logic, data-layer, or server changes.
---

# UI conventions

**Before building or editing UI, read [docs/ui-conventions.md](../../../docs/ui-conventions.md)**
for the before/after snippets and worked symmetry examples. This skill inlines the rules
you must not break, so that even without re-reading the doc your widget stays consistent.

## Rule 1 — Reuse shared components (don't hand-roll)

Before writing a `Container` + `BoxDecoration`, check whether a shared widget already
exists in `lib/common/widgets/`. Common mappings:

| If you're building… | Use this instead |
|---|---|
| Card / elevated surface | `AppCard` (`common/widgets/app_card.dart`) |
| Form field, chip group label, field layout | `LabeledField`, `NumberStepField`, `FieldLabel`, `FieldGrid` (`common/widgets/form/`) — never `InputDecoration(labelText:)` |
| Modal bottom sheet | `AppBottomSheet.show(...)` + `AppSheetBody` (`common/widgets/app_bottom_sheet.dart`) — never `showModalBottomSheet` |
| The squircle shape on any rectangular surface | `AppCard.squircleBorder(radius:)` |
| P/F/C macro indicators | `MacroCircle` / `MacroBadge` / `MacroBadgesRow` |
| Progress rendering | `ProgressPainter` |
| Toggle / segmented button | `ModeButton` |
| Calculator sheet + keypad | `CalculatorSheet`, `CalculatorKeypad`, `CalcKeyButton`, `CalculatorFieldDisplay` |
| Full-screen / inline error state | `ErrorStateWidget` / `InlineErrorWidget` |
| Snackbar / toast / error dialog | `ErrorDisplay.showError/showWarning/showSuccess` |

Read colours via `AppColors.of(context)`; frosted-surface constants via
`CustomTheme.surfaceBlurSigma` / `surfaceOpacity`. **Boundary:** `common/widgets/**`
must not import any `features/**` — if a widget is only meaningful to one feature, keep
it under that feature.

## Rule 2 — Squircles, not rounded rectangles

For **any square/rectangular surface** (cards, sheets, pills, bars, badges, buttons,
tiles) use a squircle — `AppCard.squircleBorder(radius:)`, a `ContinuousRectangleBorder`
— **never** `BorderRadius.circular(...)` / `RoundedRectangleBorder`.

```dart
// ✗ avoid — circular corners on a rectangular surface
Container(decoration: BoxDecoration(borderRadius: BorderRadius.circular(16)))

// ✓ prefer — squircle via the shared helper
DecoratedBox(decoration: ShapeDecoration(shape: AppCard.squircleBorder(radius: 16)))
```

- **Truly circular** shapes (avatars, `MacroCircle`, round FAB) stay circles — the rule
  is about rectangular shapes, not banning roundness.
- For clipping/ripples, derive the clip/`customBorder` from the **same**
  `squircleBorder(...)` so surface, ink, and clip share one shape.
- **Migration gap:** `common/theme/theme.dart` and a few widgets still use
  `BorderRadius.circular`. Convert them when you touch them; never add new circular
  corners on rectangles.

## Rule 3 — Check symmetry

- Horizontal padding == vertical padding (or deliberately, consistently related).
- Equal gaps between repeated items; equal margins from screen left/right/top.
- For a shape nested in another: uniform gap on **all four** sides, and
  `inner_radius ≈ outer_radius − gap` so corners stay concentric.

Good reference: `indicators_widget.dart` (uniform `12` gap everywhere). Known offender:
`home_bottom_nav.dart` (pill inset `7` vertical but a *fraction* horizontally → uneven
gap; bar radius `22` vs pill `14` → non-concentric). The doc explains the fix.

## Rule 4 — Keep widgets small (~200-line soft cap)

Past ~200 lines, extract sub-widget **classes**, not `_buildX()` helper methods:

```dart
// ✓ focused widget class — const constructor, rebuilds independently
class _IndicatorCard extends StatelessWidget { const _IndicatorCard({...}); ... }

// ✗ build-method helper — grows the parent, no const, rebuilds with it
Widget _buildIndicatorCard({...}) { ... }
```

`home_bottom_nav.dart` (`_HomeBottomNavTile`) is the pattern to follow. First extract
`_Foo` classes in the same file; once the file is large, move them to
`lib/features/<feature>/ui/widgets/`.

## Rule 5 — Never draw under the status bar

- Screens: `Scaffold(appBar: AppTopBar(...))`; a `Scaffold` without an app bar wraps
  its body in `SafeArea`.
- Sheets: open with `AppBottomSheet.show(...)` only. A direct `showModalBottomSheet`
  fails `test/common/app_bottom_sheet_test.dart`. A `SafeArea` inside a sheet does not
  protect the top (the route strips the inset), and `useSafeArea` alone breaks on
  Android devices that drop the inset when the keyboard opens; `AppBottomSheet.show`
  caps the height below the status bar measured before opening.
- Form sheet bodies: `AppSheetBody` (keyboard inset, gesture bar, scroll).

## Rule 6 — Labels above fields, gaps from `FieldGrid`

- Text fields: `LabeledField`; numbers with steppers: `NumberStepField`. A new
  `labelText:` fails `test/common/labeled_field_guard_test.dart`; when you move a
  listed file, delete its line from the list.
- A named chip group: `FieldLabel` above the chips.
- Field spacing: `FieldGrid` rows of 1–3 fields, `FieldGrid.gap` (12) both ways, never
  fields stacked in a bare `Column`.

- Free text over several lines (a note): `LabeledField.multiline`, a textarea that
  starts 3 lines tall and grows.

## Rule 7 — Never cut text off, wrap it

- No `TextOverflow.ellipsis` / `.fade` / `.clip` and no `maxLines` on a `Text`; long
  text wraps. In a `Row` give it `Flexible`/`Expanded`, icons at
  `CrossAxisAlignment.start`.
- A new truncation fails `test/common/no_truncation_guard_test.dart`; when you fix a
  listed file, delete its line from the list.

## Final checklist — answer before claiming the widget done

- [ ] No hand-rolled duplicate of a shared component from Rule 1's table.
- [ ] No `BorderRadius.circular` / `RoundedRectangleBorder` on a rectangular surface.
- [ ] Colours via `AppColors.of(context)`, not hard-coded greys.
- [ ] Symmetric padding; nested shapes have uniform gaps + concentric corners.
- [ ] Each widget class is under ~200 lines (or sub-widgets already extracted).
- [ ] Nothing overlaps the status bar: sheets via `AppBottomSheet.show`, screens via `AppTopBar` or `SafeArea`.
- [ ] Field labels above inputs via `LabeledField`/`NumberStepField`/`FieldLabel`, spacing via `FieldGrid`, no new `labelText`.
- [ ] No text cut off with `…`, fade or clip, and no `maxLines` on a `Text`: long text wraps.
- [ ] `flutter analyze` is clean.

For a mechanical grep-driven audit of a finished widget, use the `review-ui` skill.
