## Context

`Product.id` is a UUID, which nobody can type. `Product.barcode` exists and is looked up
with `findByBarcode`, but a barcode is 8 to 13 digits and most loose food has none.

Picking a product from a list opens `ProductWeightInputSheet`, and its callers dispatch
`EatProductEvent` (`lib/app/state/home_bloc.dart`, `_onEatProduct`). That handler
computes calories, macros and cost from the product, sets `productId`, uses the title as
the description, and calls `productRepository.recordUsage`. Records created from
`CalorieCalculatorSheet` go through `CreatingCalorieItemWithNutritionEvent`, which has a
`productId` field but never calls `recordUsage` and sets no cost.

## Goals / Non-Goals

**Goals:**
- A short number per product, chosen by the user, that survives sync.
- Picking a product by that number in `CalorieCalculatorSheet` from the dashboard, with
  the same record as picking it from the list.

**Non-Goals:**
- Codes assigned automatically, or to existing products.
- Guaranteed uniqueness across devices that edit offline at the same time.
- The ID field in meal cooking (`meal_cooking_screen.dart` uses the calculator for
  ingredients the catalogue does not cover) and in record edit
  (`record_calculator_edit_sheet.dart`, where changing the product is out of scope).
- Picking by code in `ProductWeightInputSheet`: the product is already chosen there.

## Decisions

### `int? code`, set by hand

`Product.code` is nullable, 1 to 9999. Four digits are enough for a personal catalogue
and fit the calculator field. The column is `code INTEGER NULL`, added by migration
`v023_add_product_code.dart`.

Codes are not given to existing products. A code only helps if the user remembers it,
so the user gives codes to the products they actually weigh.

### Uniqueness checked in the repository, not by an index

`ProductRepositoryInterface` gets:

```
Future<List<Product>> findByCode(Profile profile, int code);   // all matches
Future<int> nextFreeCode(Profile profile);                      // max + 1, min 1
```

The form refuses to save a code another product of the profile has. There is no unique
index: two devices offline can each give code 17 to a different product, and an index
would make the sync insert fail. `findByCode` returns a list so that case stays visible
instead of picking one product at random.

### Product form

`AddEditProductScreen`, the form the Products tab opens, gets a "Code" field (`ProductCodeField`; the legacy `_edit_product_form.dart` is left alone), numeric, empty by default, with the hint
"Next free: 18" from `nextFreeCode`. The user can type any free number or leave it
empty, and can change or clear it later.

### Product list

`products_tab.dart` shows `#17` before the title of a product that has a code.

### ID field in the calculator

`NutritionCalculatorWidget` gets `NutritionField.productCode`, labelled "ID", as the
first field, shown only when the sheet receives a product lookup. Input goes through
`CalculatorKeypad` like the other fields; the `→` key moves from ID to Weight.

`CalorieCalculatorSheet` gets an optional `ProductsByCode? findProductsByCode`, a
function from a code to the active profile's products with it, rather than a repository
and a profile: the sheet needs nothing else from either, and tests pass a list. Only
`CalorieInputBottomSheetV2` passes it, so the ID field
appears only from "+" on the dashboard. `common/widgets` keeps importing only `core`.

The field matches as the user types, with no extra key:

| ID field | Result |
|---|---|
| empty | no product, fields untouched |
| one product has this code | its title is shown under the field; Calories (or P/F/C in "From macros") are filled from its per-100 g values |
| no product has this code | "No product #17"; no product, fields untouched |
| two products have this code | "#17: Cocoa, Oats — change one of the codes"; no product, fields untouched |

A product without a value for a per-100 g field leaves that field empty for the user to
fill.

The sheet opens on the ID field when it has a lookup, since the scale fills the weight.
The field takes at most 4 digits. When a typed ID stops matching (17 picked Cocoa, then
179 matches nothing), the per-100 g fields go back to what they held before the pick,
so the values of a product that is no longer named do not stay behind.

### Editing after the pick unlinks

Typing in a per-100 g field after a product was picked clears the ID field and the
link. The record is then saved as a plain calculator record. Keeping the link with
values that differ from the product would give the record a cost and a usage count that
do not match what was eaten.

### Saving through `EatProductEvent`

`CalorieCalculatorResult` gets `Product? product`. When it is set,
`CalorieInputBottomSheetV2` dispatches `EatProductEvent(product, weightGrams, …)`
instead of `CreatingCalorieItemWithNutritionEvent`, so the record, its cost and
`recordUsage` are exactly those of picking the product from the list. The snackbar
reads like the one in `product_search_field.dart`.

### Serialization

`code` is added to `Product.toJson`/`fromJson`, to `_productToSyncJson` in
`sync_service.dart`, to the exporter and importer, and to the server's `products`
table. Old exports without `code` import with `code` null.

## Risks / Trade-offs

- [Two devices give the same code offline] → The calculator shows both titles and picks
  neither; the user changes one code in the form.
- [Users forget codes] → Codes are optional; search and the list keep working, and the
  list shows each code.
- [Matching while typing picks product 1 on the way to 17] → Only the fields change,
  nothing is saved until OK; the title under the field shows what will be saved.
