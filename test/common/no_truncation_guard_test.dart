import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Files that still cut text off. Delete a line when its file wraps instead;
/// never add one.
const _notFixedYet = {
  'lib/common/widgets/calculator/product_weight_input_sheet.dart',
  'lib/common/widgets/error_display.dart',
  'lib/common/widgets/mode_button.dart',
  'lib/features/calorie_tracking/ui/indicators_widget.dart',
  'lib/features/calorie_tracking/ui/proportional_edit_bottom_sheet.dart',
  'lib/features/calorie_tracking/ui/tracking_gaps_screen.dart',
  'lib/features/calorie_tracking/ui/widgets/calorie_record_row.dart',
  'lib/features/calorie_tracking/ui/widgets/history/meal_header_row.dart',
  'lib/features/calorie_tracking/ui/widgets/history/meal_options_sheet.dart',
  'lib/features/calorie_tracking/ui/widgets/history/meal_picker_sheet.dart',
  'lib/features/calorie_tracking/ui/widgets/history/move_meal_day_sheet.dart',
  'lib/features/calorie_tracking/ui/widgets/item_options_sheet.dart',
  'lib/features/calorie_tracking/ui/widgets/product_picker_sheet.dart',
  'lib/features/calorie_tracking/ui/widgets/record_calculator_edit_sheet.dart',
  'lib/features/calorie_tracking/ui/widgets/today_plan_row.dart',
  'lib/features/dashboard/ui/tabs/products_tab.dart',
  'lib/features/dashboard/ui/widgets/home_bottom_nav.dart',
  'lib/features/dashboard/ui/widgets/product_search_field.dart',
  'lib/features/dashboard/ui/widgets/recent_entries_widget.dart',
};

final _truncation = RegExp(r'TextOverflow\.(ellipsis|fade|clip)');

void main() {
  final truncating = {
    for (final file in Directory('lib').listSync(recursive: true))
      if (file is File &&
          file.path.endsWith('.dart') &&
          _truncation.hasMatch(file.readAsStringSync()))
        file.path,
  };

  test('long text wraps instead of being cut off', () {
    expect(truncating.difference(_notFixedYet), isEmpty,
        reason: 'Never cut text with TextOverflow.ellipsis, fade or clip; let '
            'it wrap onto the next line. See rule 7 of docs/ui-conventions.md');
  });

  test('every file in the list still cuts text off', () {
    expect(_notFixedYet.difference(truncating), isEmpty,
        reason: 'Fixed files must leave the list in this test');
  });
}
