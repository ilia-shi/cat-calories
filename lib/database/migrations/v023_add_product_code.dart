import 'package:sqflite/sqflite.dart';
import 'package:cat_calories/database/migrations/migration.dart';

class V023AddProductCode extends Migration {
  /// Also run by `V001InitialSchema`, after `V022AddMuscleLoad`.
  ///
  /// The index is deliberately not unique: two devices can give the same code
  /// to different products offline, and a unique index would make that sync fail.
  static const List<String> statements = [
    'ALTER TABLE products ADD COLUMN code INTEGER NULL',
    'CREATE INDEX products_profile_code_idx ON products(profile_id, code)',
  ];

  @override
  int get version => 23;

  @override
  Future<void> up(Database db) async {
    for (final statement in statements) {
      await db.execute(statement);
    }
  }
}
