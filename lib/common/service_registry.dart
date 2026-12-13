import 'package:cat_calories/common/locator.dart';
import 'package:cat_calories/database/app_database.dart';
import 'package:cat_calories/database/database_client.dart';
import 'package:cat_calories/features/calorie_tracking/data/calorie_record_sync_repository.dart';
import 'package:cat_calories/features/calorie_tracking/data/meal_sync_repository.dart';
import 'package:cat_calories/features/calorie_tracking/data/sqlite/calorie_record_repository.dart';
import 'package:cat_calories/features/calorie_tracking/data/sqlite/meal_repository.dart';
import 'package:cat_calories/features/calorie_tracking/data/sqlite/tracking_gap_repository.dart';
import 'package:cat_calories/features/calorie_tracking/data/tracking_gap_sync_repository.dart';
import 'package:cat_calories/features/metrics/data/day_metric_sync_repository.dart';
import 'package:cat_calories/features/metrics/data/sqlite/day_metric_repository.dart';
import 'package:cat_calories/features/calorie_tracking/llm_export_service.dart';
import 'package:cat_calories/features/workouts/data/sqlite/workout_record_repository.dart';
import 'package:cat_calories/features/workouts/data/workout_record_sync_repository.dart';
import 'package:cat_calories_core/features/workouts/domain/workout_repository_interfaces.dart';
import 'package:cat_calories_core/features/workouts/sync/workout_sync_adapters.dart';
import 'package:cat_calories_core/features/calorie_tracking/domain/tracking_gap_repository_interface.dart';
import 'package:cat_calories_core/features/calorie_tracking/sync/meal_sync_adapter.dart';
import 'package:cat_calories_core/features/calorie_tracking/sync/tracking_gap_sync_adapter.dart';
import 'package:cat_calories_core/features/metrics/domain/day_metric_repository_interface.dart';
import 'package:cat_calories_core/features/metrics/sync/day_metric_sync_adapter.dart';
import 'package:cat_calories_core/features/calorie_tracking/domain/meal_repository_interface.dart';
import 'package:cat_calories_core/features/calorie_tracking/sync/calorie_record_sync_adapter.dart';
import 'package:cat_calories_core/features/calorie_tracking/domain/calorie_record_repository_interface.dart';
import 'package:cat_calories/features/products/data/sqlite/product_repository.dart';
import 'package:cat_calories/features/products/data/sqlite/product_category_repository.dart';
import 'package:cat_calories_core/features/products/domain/product_repository_interface.dart';
import 'package:cat_calories_core/features/products/domain/product_category_repository_interface.dart';
import 'package:cat_calories/features/profile/data/sqlite/profile_repository.dart';
import 'package:cat_calories_core/features/profile/domain/profile_repository_interface.dart';
import 'package:cat_calories/features/waking_periods/data/sqlite/waking_period_repository.dart';
import 'package:cat_calories_core/features/waking_periods/domain/waking_period_repository_interface.dart';
import 'package:cat_calories/features/oauth/auth_client.dart';
import 'package:cat_calories/features/oauth/data/sqlite/auth_credentials_repository.dart';
import 'package:cat_calories_core/features/oauth/domain/auth_credentials_repository.dart';
import 'package:cat_calories/features/sync/data/sqlite/scoped_server_repository.dart';
import 'package:cat_calories/features/sync/data/sqlite/server_repository.dart';
import 'package:cat_calories_core/features/sync/domain/scoped_server_link_repository.dart';
import 'package:cat_calories_core/features/sync/domain/sync_server_repository.dart';
import 'package:cat_calories/features/sync/syncer.dart';
import 'package:cat_calories/features/sync/sync_service.dart';
import 'package:cat_calories/features/embedded_server/embedded_server_service.dart';
import 'package:cat_calories_core/features/sync/sync_adapter.dart';
import 'package:cat_calories/features/scale/data/bookoo_scale_connection.dart';
import 'package:cat_calories/features/scale/data/scale_ble_transport.dart';
import 'package:cat_calories/features/scale/data/scale_pairing_store.dart';
import 'package:cat_calories_core/features/scale/domain/scale_connection.dart';

void registerServices() {
  locator.registerLazySingleton<DatabaseClient>(() => AppDatabase.instance);
  locator.registerLazySingleton<CalorieRecordRepositoryInterface>(
      () => CalorieRecordRepository(locator.get<DatabaseClient>()));
  locator.registerLazySingleton<MealRepositoryInterface>(
      () => MealRepository(locator.get<DatabaseClient>()));
  locator.registerLazySingleton<TrackingGapRepositoryInterface>(
      () => TrackingGapRepository(locator.get<DatabaseClient>()));
  locator.registerLazySingleton<DayMetricRepositoryInterface>(
      () => DayMetricRepository(locator.get<DatabaseClient>()));
  locator.registerLazySingleton<WorkoutPlaceRepositoryInterface>(
      () => WorkoutPlaceRepository(locator.get<DatabaseClient>()));
  locator.registerLazySingleton<ExerciseRepositoryInterface>(
      () => ExerciseRepository(locator.get<DatabaseClient>()));
  locator.registerLazySingleton<EquipmentRepositoryInterface>(
      () => EquipmentRepository(locator.get<DatabaseClient>()));
  locator.registerLazySingleton<ExerciseEntryRepositoryInterface>(
      () => ExerciseEntryRepository(locator.get<DatabaseClient>()));
  locator.registerLazySingleton<BodyMeasurementRepositoryInterface>(
      () => BodyMeasurementRepository(locator.get<DatabaseClient>()));
  locator.registerLazySingleton<ProfileRepositoryInterface>(
    () => ProfileRepository(locator.get<DatabaseClient>()),
  );
  locator.registerLazySingleton<WakingPeriodRepositoryInterface>(
    () => WakingPeriodRepository(locator.get<DatabaseClient>()),
  );
  locator.registerLazySingleton<ProductRepositoryInterface>(
    () => ProductRepository(locator.get<DatabaseClient>()),
  );
  locator.registerLazySingleton<ProductCategoryRepositoryInterface>(
    () => ProductCategoryRepository(locator.get<DatabaseClient>()),
  );
  locator.registerLazySingleton<SyncServerRepositoryInterface>(
    () => SyncServerRepository(locator.get<DatabaseClient>()),
  );
  locator.registerLazySingleton<ScopedServerLinkRepositoryInterface>(
    () => ScopedServerLinkRepository(locator.get<DatabaseClient>()),
  );
  locator.registerLazySingleton<AuthCredentialsRepositoryInterface>(
    () => AuthCredentialsRepository(locator.get<DatabaseClient>()),
  );
  locator.registerLazySingleton<AuthClient>(() => AuthClient());
  locator.registerLazySingleton<BookooScaleConnection>(
    () => BookooScaleConnection(
      transport: UniversalBleScaleTransport(),
      store: SharedPreferencesScalePairingStore(),
    ),
  );
  locator.registerLazySingleton<ScaleConnectionInterface>(
    () => locator.get<BookooScaleConnection>(),
  );
  locator.registerLazySingleton<LlmExportService>(
    () => LlmExportService(
      locator.get<CalorieRecordRepositoryInterface>(),
      locator.get<ProductRepositoryInterface>(),
      locator.get<MealRepositoryInterface>(),
      locator.get<TrackingGapRepositoryInterface>(),
    ),
  );
  locator.registerLazySingleton<EmbeddedServerService>(() => EmbeddedServerService());
  locator.registerLazySingleton<SyncService>(() => SyncService());
  locator.registerLazySingleton<SyncAdapterRegistry>(() {
    final registry = SyncAdapterRegistry();
    registry.register(
      CalorieRecordSyncAdapter(),
      CalorieRecordSyncRepository(locator.get<CalorieRecordRepositoryInterface>()),
    );
    registry.register(
      MealSyncAdapter(),
      MealSyncRepository(locator.get<MealRepositoryInterface>()),
    );
    registry.register(
      TrackingGapSyncAdapter(),
      TrackingGapSyncRepository(locator.get<TrackingGapRepositoryInterface>()),
    );
    registry.register(
      DayMetricSyncAdapter(),
      DayMetricSyncRepository(locator.get<DayMetricRepositoryInterface>()),
    );
    registry.register(
      workoutPlaceSyncAdapter(),
      WorkoutRecordSyncRepository(
          locator.get<WorkoutPlaceRepositoryInterface>()),
    );
    registry.register(
      exerciseSyncAdapter(),
      WorkoutRecordSyncRepository(locator.get<ExerciseRepositoryInterface>()),
    );
    registry.register(
      equipmentSyncAdapter(),
      WorkoutRecordSyncRepository(locator.get<EquipmentRepositoryInterface>()),
    );
    registry.register(
      exerciseEntrySyncAdapter(),
      WorkoutRecordSyncRepository(
          locator.get<ExerciseEntryRepositoryInterface>()),
    );
    registry.register(
      bodyMeasurementSyncAdapter(),
      WorkoutRecordSyncRepository(
          locator.get<BodyMeasurementRepositoryInterface>()),
    );
    // Register more entity types here:
    // registry.register(ProductSyncAdapter(), ProductSyncRepository(...));
    return registry;
  });
  locator.registerLazySingleton<Syncer>(() => Syncer(
    serverRepo: locator.get<SyncServerRepositoryInterface>(),
    credentialsRepo: locator.get<AuthCredentialsRepositoryInterface>(),
    linkRepo: locator.get<ScopedServerLinkRepositoryInterface>(),
    profileRepo: locator.get<ProfileRepositoryInterface>(),
    registry: locator.get<SyncAdapterRegistry>(),
  ));
}
