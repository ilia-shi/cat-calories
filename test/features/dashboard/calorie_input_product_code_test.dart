import 'package:cat_calories/app/state/home_bloc.dart';
import 'package:cat_calories/app/state/home_event.dart';
import 'package:cat_calories/features/dashboard/ui/widgets/calorie_input_bottom_sheet_v2.dart';
import 'package:cat_calories_core/features/waking_periods/domain/waking_period.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../common/widgets/scale/scale_sheets_test.dart' show cocoa, tapKey;

class _RecordingBloc extends HomeBloc {
  final List<AbstractHomeEvent> events = [];

  @override
  void add(AbstractHomeEvent event) => events.add(event);
}

void main() {
  final period = WakingPeriod(
    id: 'w1',
    description: null,
    createdAt: DateTime(2026, 12, 13),
    updatedAt: DateTime(2026, 12, 13),
    startedAt: DateTime(2026, 12, 13, 8),
    endedAt: null,
    caloriesValue: 0,
    profileId: 'prof-1',
    expectedWakingTimeSeconds: 16 * 3600,
    caloriesLimitGoal: 2000,
  );

  testWidgets('a product picked by ID is saved as eating the product',
      (tester) async {
    SharedPreferences.setMockInitialValues(
        {'calorie_input_mode': 'enterCalories'});
    tester.view.physicalSize = const Size(480, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final bloc = _RecordingBloc();
    final cocoa17 = cocoa.copyWith(code: 17);

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: BlocProvider<HomeBloc>.value(
          value: bloc,
          child: CalorieInputBottomSheetV2(
            wakingPeriod: period,
            calorieItems: const [],
            findProductsByCode: (code) async => code == 17 ? [cocoa17] : [],
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();

    for (final key in '17→12.3'.split('')) {
      await tapKey(tester, key);
    }
    await tester.pumpAndSettle();
    await tapKey(tester, 'OK');
    await tester.pumpAndSettle();

    final event = bloc.events.whereType<EatProductEvent>().single;
    expect(event.product, same(cocoa17));
    expect(event.weightGrams, 12.3);
    expect(event.wakingPeriod, same(period));
    expect(bloc.events.whereType<CreatingCalorieItemWithNutritionEvent>(),
        isEmpty);
  });
}
