import 'package:sqflite/sqflite.dart';
import 'package:cat_calories/database/migrations/migration.dart';

class V021AddWorkouts extends Migration {
  /// Also run by `V001InitialSchema`, so a fresh install and an upgrade build
  /// the same tables.
  static const List<String> statements = [
    '''
      CREATE TABLE workout_places(
        id TEXT PRIMARY KEY NOT NULL,
        profile_id TEXT NOT NULL,
        name TEXT NOT NULL,
        latitude REAL NULL,
        longitude REAL NULL,
        archived_at INT NULL,
        created_at INT NOT NULL,
        updated_at INT NOT NULL,
        deleted_at INT NULL,
        FOREIGN KEY(profile_id) REFERENCES profiles(id)
      )
    ''',
    '''
      CREATE TABLE exercises(
        id TEXT PRIMARY KEY NOT NULL,
        profile_id TEXT NOT NULL,
        name TEXT NOT NULL,
        technique_note TEXT NULL,
        reference_url TEXT NULL,
        archived_at INT NULL,
        created_at INT NOT NULL,
        updated_at INT NOT NULL,
        deleted_at INT NULL,
        FOREIGN KEY(profile_id) REFERENCES profiles(id)
      )
    ''',
    '''
      CREATE TABLE equipment(
        id TEXT PRIMARY KEY NOT NULL,
        profile_id TEXT NOT NULL,
        place_id TEXT NOT NULL,
        name TEXT NOT NULL,
        exercise_id TEXT NULL,
        weight_unit TEXT NULL,
        setup_note TEXT NULL,
        load_note TEXT NULL,
        archived_at INT NULL,
        created_at INT NOT NULL,
        updated_at INT NOT NULL,
        deleted_at INT NULL,
        FOREIGN KEY(profile_id) REFERENCES profiles(id)
      )
    ''',
    '''
      CREATE TABLE exercise_entries(
        id TEXT PRIMARY KEY NOT NULL,
        profile_id TEXT NOT NULL,
        exercise_id TEXT NOT NULL,
        place_id TEXT NULL,
        equipment_id TEXT NULL,
        performed_at INT NOT NULL,
        status TEXT NOT NULL,
        skip_reason TEXT NULL,
        note TEXT NULL,
        sets_json TEXT NOT NULL,
        created_at INT NOT NULL,
        updated_at INT NOT NULL,
        deleted_at INT NULL,
        FOREIGN KEY(profile_id) REFERENCES profiles(id)
      )
    ''',
    'CREATE INDEX exercise_entries_profile_exercise_idx '
        'ON exercise_entries(profile_id, exercise_id, performed_at)',
    'CREATE INDEX exercise_entries_profile_performed_idx '
        'ON exercise_entries(profile_id, performed_at)',
  ];

  @override
  int get version => 21;

  @override
  Future<void> up(Database db) async {
    for (final statement in statements) {
      await db.execute(statement);
    }
  }
}
