import 'package:sqflite/sqflite.dart';
import 'package:cat_calories/database/migrations/migration.dart';
import 'package:cat_calories/database/migrations/v001_initial_schema.dart';
import 'package:cat_calories/database/migrations/v002_add_nutrition_columns.dart';
import 'package:cat_calories/database/migrations/v003_add_package_weight.dart';
import 'package:cat_calories/database/migrations/v004_add_category_support.dart';
import 'package:cat_calories/database/migrations/v005_add_product_id_and_indexes.dart';
import 'package:cat_calories/database/migrations/v006_migrate_calorie_items_to_uuid.dart';
import 'package:cat_calories/database/migrations/v007_add_calorie_items_updated_at.dart';
import 'package:cat_calories/database/migrations/v008_migrate_profiles_to_uuid.dart';
import 'package:cat_calories/database/migrations/v009_migrate_waking_periods_to_uuid.dart';
import 'package:cat_calories/database/migrations/v010_add_sync_servers.dart';
import 'package:cat_calories/database/migrations/v011_add_auth_credentials.dart';
import 'package:cat_calories/database/migrations/v012_add_server_urls.dart';
import 'package:cat_calories/database/migrations/v013_add_price_and_cost.dart';
import 'package:cat_calories/database/migrations/v014_add_meals.dart';
import 'package:cat_calories/database/migrations/v015_add_color_label.dart';
import 'package:cat_calories/database/migrations/v016_add_planned_for.dart';
import 'package:cat_calories/database/migrations/v017_backfill_day_key.dart';
import 'package:cat_calories/database/migrations/v018_rename_record_day.dart';
import 'package:cat_calories/database/migrations/v019_add_tracking_gaps.dart';
import 'package:cat_calories/database/migrations/v020_add_day_metrics.dart';
import 'package:cat_calories/database/migrations/v021_add_workouts.dart';
import 'package:cat_calories/database/migrations/v022_add_muscle_load.dart';
import 'package:cat_calories/database/migrations/v023_add_product_code.dart';

class MigrationRunner {
  static const currentVersion = 23;

  static final List<Migration> _migrations = [
    V002AddNutritionColumns(),
    V003AddPackageWeight(),
    V004AddCategorySupport(),
    V005AddProductIdAndIndexes(),
    V006MigrateCalorieItemsToUuid(),
    V007AddCalorieItemsUpdatedAt(),
    V008MigrateProfilesToUuid(),
    V009MigrateWakingPeriodsToUuid(),
    V010AddSyncServers(),
    V011AddAuthCredentials(),
    V012AddServerUrls(),
    V013AddPriceAndCost(),
    V014AddMeals(),
    V015AddColorLabel(),
    V016AddPlannedFor(),
    V017BackfillDayKey(),
    V018RenameRecordDay(),
    V019AddTrackingGaps(),
    V020AddDayMetrics(),
    V021AddWorkouts(),
    V022AddMuscleLoad(),
    V023AddProductCode(),
  ];

  Future<void> onCreate(Database db, int version) async {
    await V001InitialSchema().up(db);
  }

  Future<void> onUpgrade(Database db, int oldVersion, int newVersion) async {
    for (final migration in _migrations) {
      if (migration.version > oldVersion && migration.version <= newVersion) {
        await migration.up(db);
      }
    }
  }

  Future<void> onDowngrade(Database db, int oldVersion, int newVersion) async {
    // Downgrades not supported
  }
}
