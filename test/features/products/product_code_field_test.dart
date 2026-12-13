import 'package:cat_calories/features/dashboard/ui/tabs/products_tab.dart';
import 'package:cat_calories/features/products/ui/product_code_field.dart';
import 'package:cat_calories_core/features/products/domain/product.dart';
import 'package:cat_calories_core/features/products/domain/product_repository_interface.dart';
import 'package:cat_calories_core/features/profile/domain/profile.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Product _product(String id, String title, int? code) => Product(
      id: id,
      title: title,
      description: null,
      usesCount: 0,
      createdAt: DateTime(2026),
      updatedAt: DateTime(2026),
      profileId: 'p1',
      barcode: null,
      sortOrder: 0,
      code: code,
    );

class _CodeRepo implements ProductRepositoryInterface {
  final List<Product> products;

  _CodeRepo(this.products);

  @override
  Future<List<Product>> findByCode(Profile profile, int code) async =>
      products.where((p) => p.code == code).toList();

  @override
  Future<int> nextFreeCode(Profile profile) async =>
      products.map((p) => p.code ?? 0).fold(0, (a, b) => a > b ? a : b) + 1;

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      super.noSuchMethod(invocation);
}

void main() {
  final me = Profile(
    id: 'p1',
    name: 'Me',
    wakingTimeSeconds: 0,
    caloriesLimitGoal: 2000,
    createdAt: DateTime(2026),
    updatedAt: DateTime(2026),
  );
  final cocoa = _product('c', 'Cocoa', 17);

  Future<GlobalKey<ProductCodeFieldState>> pumpField(
    WidgetTester tester, {
    String text = '',
    String? productId,
  }) async {
    final key = GlobalKey<ProductCodeFieldState>();
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: ProductCodeField(
          key: key,
          controller: TextEditingController(text: text),
          profile: me,
          productId: productId,
          repository: _CodeRepo([cocoa, _product('o', 'Oats', null)]),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    return key;
  }

  testWidgets('an empty field suggests the next free code', (tester) async {
    final key = await pumpField(tester);
    expect(find.text('Next free: 18'), findsOneWidget);
    expect(await key.currentState!.check(), isTrue);
    expect(key.currentState!.code, isNull);
  });

  testWidgets('a code another product has is refused', (tester) async {
    final key = await pumpField(tester, text: '17', productId: 'o');
    expect(await key.currentState!.check(), isFalse);
    await tester.pump();
    expect(find.text('Code 17 is used by Cocoa'), findsOneWidget);
  });

  testWidgets('typing clears the refusal', (tester) async {
    final key = await pumpField(tester, text: '17', productId: 'o');
    await key.currentState!.check();
    await tester.pump();
    await tester.enterText(find.byType(TextField), '18');
    await tester.pump();
    expect(find.textContaining('is used by'), findsNothing);
    expect(await key.currentState!.check(), isTrue);
    expect(key.currentState!.code, 18);
  });

  testWidgets('a product keeps its own code', (tester) async {
    final key = await pumpField(tester, text: '17', productId: 'c');
    expect(await key.currentState!.check(), isTrue);
  });

  testWidgets('codes outside 1 to 9999 are refused', (tester) async {
    for (final text in ['0', '10000', '1.5']) {
      final key = await pumpField(tester, text: text);
      expect(await key.currentState!.check(), isFalse, reason: text);
      await tester.pump();
      expect(find.text('Code must be a whole number from 1 to 9999'),
          findsOneWidget);
    }
  });

  test('the list shows #code before the title', () {
    expect(listedProductTitle(cocoa), '#17 Cocoa');
    expect(listedProductTitle(_product('o', 'Oats', null)), 'Oats');
  });
}
