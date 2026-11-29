import 'package:cat_calories_core/features/sync/sync_adapter.dart';
import 'package:cat_calories_core/features/workouts/domain/workout_record.dart';
import 'package:cat_calories_core/features/workouts/domain/workout_repository_interfaces.dart';

class WorkoutRecordSyncRepository<T extends WorkoutRecord>
    extends SyncEntityRepository<T> {
  final WorkoutRecordRepositoryInterface<T> _repo;

  WorkoutRecordSyncRepository(this._repo);

  @override
  Future<List<T>> findAllByScopes(Set<String> scopes) async {
    final all = await _repo.findAll();

    return all.where((record) => scopes.contains(record.profileId)).toList();
  }

  @override
  Future<T?> findById(String id) => _repo.find(id);

  @override
  Future<void> upsert(T entity) => _repo.save(entity);

  @override
  Future<void> deleteById(String id) => _repo.purge(id);
}
