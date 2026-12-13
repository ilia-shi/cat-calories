import 'package:cat_calories/common/widgets/calculator/calorie_calculator_sheet.dart';
import 'package:cat_calories/common/widgets/calculator/product_weight_input_sheet.dart';
import 'package:cat_calories/features/calorie_tracking/ui/proportional_edit_bottom_sheet.dart';
import 'package:cat_calories_core/features/calorie_tracking/domain/calorie_record.dart';
import 'package:cat_calories_core/features/products/domain/product.dart';
import 'package:cat_calories_core/features/scale/domain/scale_connection.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_scale_connection.dart';

final cocoa = Product(
  id: 'p1',
  title: 'Cocoa',
  description: null,
  usesCount: 0,
  createdAt: DateTime(2026, 1, 1),
  updatedAt: DateTime(2026, 1, 1),
  profileId: 'prof-1',
  barcode: null,
  sortOrder: 0,
  caloriesPer100g: 228,
  proteinsPer100g: 20,
  fatsPer100g: 15,
  carbsPer100g: 10,
);

final plate = CalorieRecord(
  id: 'r1',
  value: 400,
  description: 'Pasta',
  sortOrder: 0,
  eatenAt: DateTime(2026, 12, 13),
  createdAt: DateTime(2026, 12, 13),
  profileId: 'prof-1',
  wakingPeriodId: null,
  weightGrams: 200,
);

Future<void> pumpBody(WidgetTester tester, Widget body) async {
  await tester.pumpWidget(MaterialApp(home: Scaffold(body: body)));
  await tester.pumpAndSettle();
}

Future<void> tapKey(WidgetTester tester, String label) async {
  final finder = label == '→' ? find.byIcon(Icons.arrow_forward) : find.text(label).last;
  await tester.tap(finder);
  await tester.pump();
}

void main() {
  late FakeScaleConnection scale;

  setUp(() {
    scale = FakeScaleConnection();
    SharedPreferences.setMockInitialValues({'calorie_input_mode': 'enterCalories'});
  });

  group('ProductWeightInputSheet', () {
    late List<ProductWeightResult> saved;

    Future<void> pump(WidgetTester tester) async {
      saved = [];
      await pumpBody(
        tester,
        ProductWeightInputSheet(
          product: cocoa,
          onSubmit: saved.add,
          scaleConnection: scale,
        ),
      );
    }

    testWidgets('follows a negative reading and saves its absolute value, then tares',
        (tester) async {
      await pump(tester);
      scale.emit(-12.3);
      await tester.pump();

      expect(find.text('12.3'), findsOneWidget);
      expect(find.textContaining('Scale −12.3 g'), findsOneWidget);

      await tapKey(tester, 'OK');
      await tester.pumpAndSettle();
      expect(saved.single.weightGrams, 12.3);
      expect(saved.single.calories, closeTo(28.0, 0.1));
      expect(scale.tareCalls, [true]);
    });

    testWidgets('typed weight wins and saving it does not tare', (tester) async {
      await pump(tester);
      scale.emit(182.4);
      await tester.pump();
      await tapKey(tester, 'C');
      await tapKey(tester, '1');
      await tapKey(tester, '5');
      await tapKey(tester, '0');
      scale.emit(190.0);
      await tester.pump();

      expect(find.text('150'), findsOneWidget);
      await tapKey(tester, 'OK');
      await tester.pumpAndSettle();
      expect(saved.single.weightGrams, 150);
      expect(scale.tareCalls, isEmpty);
    });

    testWidgets('Tare button sends a tare', (tester) async {
      await pump(tester);
      await tester.tap(find.text('Tare'));
      await tester.pumpAndSettle();
      expect(scale.tareCalls, [false]);
    });

    testWidgets('a lost connection keeps the weight and OK still works', (tester) async {
      await pump(tester);
      scale.emit(45.0);
      await tester.pump();
      scale.setStatus(ScaleStatus.notFound);
      await tester.pump();

      expect(find.text('45.0'), findsOneWidget);
      expect(find.text('Scale: Not found'), findsOneWidget);
      await tapKey(tester, 'OK');
      await tester.pumpAndSettle();
      expect(saved.single.weightGrams, 45.0);
    });

    testWidgets('no paired scale shows no scale row', (tester) async {
      scale = FakeScaleConnection(status: ScaleStatus.notPaired);
      await pump(tester);
      expect(find.text('Tare'), findsNothing);
      expect(find.textContaining('Scale'), findsNothing);
    });
  });

  group('ProportionalEditBottomSheet', () {
    late List<ProportionalEditResult> saved;

    Future<void> pump(WidgetTester tester) async {
      saved = [];
      await pumpBody(
        tester,
        ProportionalEditBottomSheet(
          item: plate,
          onSave: saved.add,
          scaleConnection: scale,
        ),
      );
    }

    testWidgets('follows the scale and saves without taring', (tester) async {
      await pump(tester);
      scale.emit(310.0);
      await tester.pump();

      expect(find.textContaining('Scale +310.0 g'), findsOneWidget);
      await tapKey(tester, 'Save');
      await tester.pumpAndSettle();
      expect(saved.single.weightGrams, 310.0);
      expect(saved.single.calories, closeTo(620, 0.1));
      expect(scale.tareCalls, isEmpty);
    });

    testWidgets('no paired scale shows no Tare button', (tester) async {
      scale = FakeScaleConnection(status: ScaleStatus.notPaired);
      await pump(tester);
      expect(find.text('Tare'), findsNothing);
    });
  });

  group('CalorieCalculatorSheet', () {
    late List<CalorieCalculatorResult> saved;

    Future<void> pump(WidgetTester tester, {double? initialWeightGrams}) async {
      saved = [];
      await pumpBody(
        tester,
        CalorieCalculatorSheet(
          onSubmit: saved.add,
          scaleConnection: scale,
          initialWeightGrams: initialWeightGrams,
          initialCalories: initialWeightGrams == null ? null : 300,
        ),
      );
    }

    testWidgets('in Enter calories, follows the scale, saves and tares', (tester) async {
      await pump(tester);
      scale.emit(-12.3);
      await tester.pump();
      expect(find.textContaining('Scale −12.3 g'), findsOneWidget);

      await tapKey(tester, '→');
      await tapKey(tester, '2');
      await tapKey(tester, '0');
      await tapKey(tester, '0');
      scale.emit(-20.0);
      await tester.pump();

      await tapKey(tester, 'OK');
      await tester.pumpAndSettle();
      expect(saved.single.weightGrams, 20.0);
      expect(saved.single.calories, closeTo(40, 0.1));
      expect(scale.tareCalls, [true]);
    });

    testWidgets('a weight that does not settle is not saved', (tester) async {
      await pump(tester);
      scale.emit(-12.3, stable: false);
      await tester.pump();
      await tapKey(tester, '→');
      await tapKey(tester, '1');

      await tapKey(tester, 'OK');
      await tester.pump(const Duration(seconds: 4));
      expect(saved, isEmpty);
      expect(find.text('Weight has not settled'), findsOneWidget);
    });

    testWidgets('an edited record keeps its weight until the scale changes',
        (tester) async {
      scale.emit(39.4);
      await pump(tester, initialWeightGrams: 150);
      expect(find.text('150'), findsWidgets);

      scale.emit(160.0);
      await tester.pump();
      expect(find.text('160.0'), findsWidgets);
    });

    testWidgets('Quick add shows no scale row', (tester) async {
      SharedPreferences.setMockInitialValues({'calorie_input_mode': 'simple'});
      await pump(tester);
      expect(find.text('Tare'), findsNothing);
    });
  });
}
