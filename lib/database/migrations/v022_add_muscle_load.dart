import 'package:sqflite/sqflite.dart';
import 'package:cat_calories/database/migrations/migration.dart';

class V022AddMuscleLoad extends Migration {
  /// Also run by `V001InitialSchema`, after `V021AddWorkouts`.
  static const List<String> statements = [
    'ALTER TABLE exercises ADD COLUMN muscles_json TEXT NULL',
    '''
      CREATE TABLE body_measurements(
        id TEXT PRIMARY KEY NOT NULL,
        profile_id TEXT NOT NULL,
        kind TEXT NOT NULL,
        side TEXT NULL,
        day TEXT NOT NULL,
        value REAL NOT NULL,
        note TEXT NULL,
        created_at INT NOT NULL,
        updated_at INT NOT NULL,
        deleted_at INT NULL,
        FOREIGN KEY(profile_id) REFERENCES profiles(id)
      )
    ''',
    'CREATE INDEX body_measurements_profile_kind_day_idx '
        'ON body_measurements(profile_id, kind, day)',
  ];

  @override
  int get version => 22;

  @override
  Future<void> up(Database db) async {
    for (final statement in statements) {
      await db.execute(statement);
    }
  }
}
