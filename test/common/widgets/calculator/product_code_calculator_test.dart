import 'package:cat_calories/common/widgets/calculator/calorie_calculator_sheet.dart';
import 'package:cat_calories_core/features/products/domain/product.dart';
import 'package:cat_calories_core/features/scale/domain/scale_connection.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../scale/fake_scale_connection.dart';
import '../scale/scale_sheets_test.dart' show cocoa, tapKey;

Product _oats({int code = 17}) => cocoa.copyWith(
      id: 'p2',
      title: 'Oats',
      caloriesPer100g: 370,
      code: code,
    );

void main() {
  late List<CalorieCalculatorResult> saved;
  final cocoa17 = cocoa.copyWith(code: 17);

  setUp(() {
    saved = [];
    SharedPreferences.setMockInitialValues(
        {'calorie_input_mode': 'enterCalories'});
  });

  Future<void> pump(
    WidgetTester tester, {
    List<Product>? products,
    bool withLookup = true,
  }) async {
    final catalogue = products ?? [cocoa17];
    tester.view.physicalSize = const Size(480, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: CalorieCalculatorSheet(
          onSubmit: saved.add,
          scaleConnection:
              FakeScaleConnection(status: ScaleStatus.notPaired),
          findProductsByCode: withLookup
              ? (code) async =>
                  catalogue.where((p) => p.code == code).toList()
              : null,
        ),
      ),
    ));
    await tester.pumpAndSettle();
  }

  Future<void> type(WidgetTester tester, String keys) async {
    for (final key in keys.split('')) {
      await tapKey(tester, key);
    }
    await tester.pumpAndSettle();
  }

  Future<void> showCalories(WidgetTester tester) async {
    await tester.tap(find.text('Cal'));
    await tester.pumpAndSettle();
  }

  testWidgets('one match shows the title and fills the per-100 g fields',
      (tester) async {
    await pump(tester);
    await type(tester, '17');

    expect(find.text('#17  Cocoa'), findsOneWidget);
    await showCalories(tester);
    expect(find.text('228'), findsOneWidget);
  });

  testWidgets('no match says so and changes no field', (tester) async {
    await pump(tester);
    await type(tester, '99');

    expect(find.text('#99  No product #99'), findsOneWidget);
    await showCalories(tester);
    expect(find.text('0'), findsWidgets);
    expect(find.text('228'), findsNothing);
  });

  testWidgets('a code shared after sync names both products and picks none',
      (tester) async {
    await pump(tester, products: [cocoa17, _oats()]);
    await type(tester, '17');

    expect(find.text('#17  #17: Cocoa, Oats — change one of the codes'),
        findsOneWidget);
    await showCalories(tester);
    expect(find.text('228'), findsNothing);
  });

  testWidgets('a code that stops matching puts the fields back',
      (tester) async {
    await pump(tester);
    await type(tester, '179');

    expect(find.textContaining('No product #179'), findsOneWidget);
    await showCalories(tester);
    expect(find.text('228'), findsNothing);
  });

  testWidgets('other callers get no ID field', (tester) async {
    await pump(tester, withLookup: false);

    expect(find.text('ID'), findsNothing);
    expect(find.text('Weight'), findsOneWidget);
  });

  testWidgets('OK with a picked product returns the product and the weight',
      (tester) async {
    await pump(tester);
    await type(tester, '17→12.3');
    await tapKey(tester, 'OK');
    await tester.pumpAndSettle();

    expect(saved.single.product, same(cocoa17));
    expect(saved.single.weightGrams, 12.3);
    expect(saved.single.calories, closeTo(28.04, 0.01));
  });

  testWidgets('typing calories after the pick clears the ID and the link',
      (tester) async {
    await pump(tester);
    await type(tester, '17→12.3');
    await showCalories(tester);
    await type(tester, 'C300');

    expect(find.textContaining('Cocoa'), findsNothing);
    await tapKey(tester, 'OK');
    await tester.pumpAndSettle();

    expect(saved.single.product, isNull);
    expect(saved.single.calories, closeTo(36.9, 0.01));
  });
}
