## 1. Domain and data

- [ ] 1.1 Add `int? code` to `Product`, its constructor, `toJson` and `fromJson`
- [ ] 1.2 Add `findByCode` and `nextFreeCode` to `ProductRepositoryInterface`, and implement them in `ProductRepository`
- [ ] 1.3 Add migration `v023_add_product_code.dart` (check the directory for the real highest number first) with `code INTEGER NULL` and an index on `(profile_id, code)`
- [ ] 1.4 Add `code` to `_productToSyncJson` in `sync_service.dart`, to the exporter and importer, and to the server's `products` table
- [ ] 1.5 Unit-test `findByCode` (none, one, two matches) and `nextFreeCode` (no codes, gaps)

## 2. Product form and list

- [ ] 2.1 Add the "Code" field to `_edit_product_form.dart` with the next-free hint and the "Code N is used by X" error
- [ ] 2.2 Show `#<code>` before the title in `products_tab.dart`
- [ ] 2.3 Widget-test the form for "Product code" and "Unique code per profile"

## 3. Calculator

- [ ] 3.1 Add `NutritionField.productCode` ("ID") to `NutritionCalculatorWidget`, shown only with a product lookup, first in the `→` order
- [ ] 3.2 Match as the user types; show the title, "No product #N" or the duplicate message; fill the per-100 g fields for the current mode
- [ ] 3.3 Clear the ID and the link when a per-100 g field is typed in after the pick
- [ ] 3.4 Add `productLookup` and `profile` to `CalorieCalculatorSheet`, and `Product? product` to `CalorieCalculatorResult`
- [ ] 3.5 Pass the lookup from `CalorieInputBottomSheetV2` and dispatch `EatProductEvent` when the result carries a product
- [ ] 3.6 Widget-test every scenario of "Picking a product by code" and "Saving a picked product"

## 4. Verification

- [ ] 4.1 `cd packages/core && dart test`
- [ ] 4.2 `cd packages/server && dart analyze && dart test`
- [ ] 4.3 `flutter test`, `flutter analyze` and `make arch`
- [ ] 4.4 Run the `review-ui` skill on the changed widgets
- [ ] 4.5 On a phone: give a product a code, pick it by code from "+", save, and check the record, its cost and the product's uses count
