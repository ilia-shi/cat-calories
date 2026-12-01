import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Files that still float a label inside their input. Delete a line when its
/// file moves to LabeledField; never add one.
const _notMovedYet = {
  'lib/features/calorie_tracking/ui/edit_calorie_item_screen.dart',
  'lib/features/calorie_tracking/ui/meal_cooking_screen.dart',
  'lib/features/calorie_tracking/ui/meal_edit_screen.dart',
  'lib/features/calorie_tracking/ui/widgets/history/meal_title_dialog.dart',
  'lib/features/calorie_tracking/ui/widgets/history/plan_meal_sheet.dart',
  'lib/features/calorie_tracking/ui/widgets/rate_meals_row.dart',
  'lib/features/oauth/ui/login_screen.dart',
  'lib/features/oauth/ui/register_screen.dart',
  'lib/features/planning/ui/edit_plan_form.dart',
  'lib/features/products/ui/add_edit_product_screen.dart',
  'lib/features/products/ui/categories_screen.dart',
  'lib/features/products/ui/_edit_product_form.dart',
  'lib/features/profile/ui/create_profile_screen.dart',
  'lib/features/sync/ui/servers_screen.dart',
  'lib/features/waking_periods/ui/edit_waking_period_screen.dart',
  'lib/features/workouts/ui/catalog/catalog_sheet_frame.dart',
  'lib/features/workouts/ui/entry/entry_status_sheet.dart',
  'lib/features/workouts/ui/muscles/measurement_row.dart',
  'lib/features/workouts/ui/text_input_dialog.dart',
};

void main() {
  final usingLabelText = {
    for (final file in Directory('lib').listSync(recursive: true))
      if (file is File &&
          file.path.endsWith('.dart') &&
          file.readAsStringSync().contains('labelText:'))
        file.path,
  };

  test('new fields put their label above with LabeledField', () {
    expect(usingLabelText.difference(_notMovedYet), isEmpty,
        reason: 'Use LabeledField or NumberStepField with FieldGrid '
            '(lib/common/widgets/form/) instead of InputDecoration.labelText; '
            'see docs/ui-conventions.md');
  });

  test('every file in the list still uses labelText', () {
    expect(_notMovedYet.difference(usingLabelText), isEmpty,
        reason: 'Moved files must leave the list in this test');
  });
}
