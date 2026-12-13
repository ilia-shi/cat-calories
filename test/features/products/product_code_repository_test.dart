import 'package:cat_calories/database/migrations/v001_initial_schema.dart';
import 'package:cat_calories/features/products/data/sqlite/product_repository.dart';
import 'package:cat_calories_core/features/products/domain/product.dart';
import 'package:cat_calories_core/features/profile/domain/profile.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../calorie_tracking/day_key_test_client.dart';

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  late Database db;
  late ProductRepository products;

  final me = Profile(
    id: 'p1',
    name: 'Me',
    wakingTimeSeconds: 0,
    caloriesLimitGoal: 2000,
    createdAt: DateTime(2026),
    updatedAt: DateTime(2026),
  );

  Product product(String title, {int? code, String profileId = 'p1'}) => Product(
        id: null,
        title: title,
        description: null,
        usesCount: 0,
        createdAt: DateTime(2026),
        updatedAt: DateTime(2026),
        profileId: profileId,
        barcode: null,
        sortOrder: 0,
        code: code,
      );

  setUp(() async {
    db = await databaseFactory.openDatabase(inMemoryDatabasePath);
    await db.execute('PRAGMA foreign_keys = OFF');
    await V001InitialSchema().up(db);
    products = ProductRepository(TestDatabaseClient(db));
  });

  tearDown(() async => db.close());

  group('findByCode', () {
    test('finds nothing for an unused code', () async {
      await products.insert(product('Cocoa', code: 17));
      expect(await products.findByCode(me, 99), isEmpty);
    });

    test('finds the one product with the code', () async {
      await products.insert(product('Cocoa', code: 17));
      await products.insert(product('Oats', code: 18));
      final found = await products.findByCode(me, 17);
      expect(found.map((p) => p.title), ['Cocoa']);
      expect(found.single.code, 17);
    });

    test('returns every product sharing a code', () async {
      await products.insert(product('Oats', code: 17));
      await products.insert(product('Cocoa', code: 17));
      final found = await products.findByCode(me, 17);
      expect(found.map((p) => p.title), ['Cocoa', 'Oats']);
    });

    test('ignores other profiles', () async {
      await products.insert(product('Cocoa', code: 17, profileId: 'p2'));
      expect(await products.findByCode(me, 17), isEmpty);
    });
  });

  group('nextFreeCode', () {
    test('is 1 when no product has a code', () async {
      await products.insert(product('Cocoa'));
      expect(await products.nextFreeCode(me), 1);
    });

    test('is the highest code plus one, past gaps', () async {
      await products.insert(product('Cocoa', code: 3));
      await products.insert(product('Oats', code: 17));
      await products.insert(product('Milk'));
      expect(await products.nextFreeCode(me), 18);
    });
  });

  test('a cleared code frees the number', () async {
    final cocoa = await products.insert(product('Cocoa', code: 17));
    cocoa.code = null;
    await products.update(cocoa);
    expect(await products.findByCode(me, 17), isEmpty);
    expect(await products.nextFreeCode(me), 1);
  });

  test('code survives toJson and fromJson, and old JSON has none', () {
    final json = product('Cocoa', code: 17).toJson();
    expect(Product.fromJson(json).code, 17);
    json.remove('code');
    expect(Product.fromJson(json).code, isNull);
  });
}
