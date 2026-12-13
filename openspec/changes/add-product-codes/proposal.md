## Why

With the scale filling the weight, finding the product becomes the slow step. Products
the user weighs every day (cocoa, oats, milk) can carry a short number, and typing that
number on the calculator keypad is faster than searching the list. The same number is
what the Cardputer sends in `add-cardputer-remote`.

## What Changes

- A product gets an optional numeric code, e.g. `17`, set by hand in the product form.
  The form suggests the next free number. Existing products get no code.
- A code is unique within a profile. The form refuses a code another product already
  has.
- The product list shows the code next to the title.
- `CalorieCalculatorSheet`, opened from "+" on the dashboard, gets an "ID" field in the
  "Enter calories" and "From macros" modes. Typing a code on the calculator keypad picks
  the product, shows its title and fills the per-100 g fields from it. OK then saves the
  record exactly as picking the product from the list does: linked to the product, with
  its cost, and counted in its usage.
- Changing a per-100 g field after the product was picked unlinks the record from the
  product.

## Capabilities

### New Capabilities

- `product-codes`: the code on a product, its uniqueness, and picking a product by code
  in the calculator.

### Modified Capabilities

None.

## Impact

- `packages/core/lib/features/products/domain/product.dart`: `int? code`.
- `packages/core/lib/features/products/domain/product_repository_interface.dart`:
  `findByCode`, `nextFreeCode`.
- `lib/features/products/data/sqlite/product_repository.dart`, a new migration
  `lib/database/migrations/v023_add_product_code.dart`.
- `lib/features/products/ui/_edit_product_form.dart` and the product list in
  `lib/features/dashboard/ui/tabs/products_tab.dart`.
- `lib/common/widgets/nutrition_calculator_widget.dart`,
  `lib/common/widgets/calculator/calorie_calculator_sheet.dart`,
  `lib/features/dashboard/ui/widgets/calorie_input_bottom_sheet_v2.dart`.
- Product serialization: `lib/features/sync/sync_service.dart`,
  `lib/features/calorie_tracking/calorie_exporter.dart` and its importer, and the
  `products` table in `packages/server/lib/data/sqlite/database.dart`.
- No change to `api/openapi.yaml`: it has no product schema.
- Independent of `add-themis-mini-scale`; `add-cardputer-remote` needs both.
