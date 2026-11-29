import 'package:cat_calories_core/features/data_transfer/domain/record_reader.dart';
import 'package:cat_calories_core/features/data_transfer/domain/set_reader.dart';
import 'package:cat_calories_core/features/data_transfer/domain/transfer_ids.dart';
import 'package:cat_calories_core/features/data_transfer/domain/transfer_scope.dart';
import 'package:cat_calories_core/features/workouts/domain/equipment.dart';
import 'package:cat_calories_core/features/workouts/domain/exercise.dart';
import 'package:cat_calories_core/features/workouts/domain/exercise_entry.dart';
import 'package:cat_calories_core/features/workouts/domain/exercise_set.dart';
import 'package:cat_calories_core/features/workouts/domain/muscle_group.dart';
import 'package:cat_calories_core/features/workouts/domain/workout_place.dart';
import 'package:cat_calories_core/features/workouts/domain/workout_record.dart';

/// Workout records of one file, or the stored ones of every profile.
final class WorkoutRecords {
  final List<WorkoutPlace> places;
  final List<Equipment> equipment;
  final List<Exercise> exercises;
  final List<ExerciseEntry> entries;

  const WorkoutRecords({
    this.places = const [],
    this.equipment = const [],
    this.exercises = const [],
    this.entries = const [],
  });
}

/// Live records of [profileId], plus deleted catalog records a written entry
/// or piece of equipment points at, so the file stays importable.
String buildWorkoutsFile(
  WorkoutRecords stored, {
  required String profileId,
  required DateTime now,
}) {
  List<T> own<T extends WorkoutRecord>(List<T> records) =>
      records.where((record) => record.profileId == profileId).toList();

  final entries = own(stored.entries).where((e) => e.deletedAt == null).toList()
    ..sort((a, b) => a.performedAt.compareTo(b.performedAt));
  final usedEquipment = {
    for (final e in entries)
      if (e.equipmentId != null) e.equipmentId!,
  };
  final equipment = own(stored.equipment)
      .where((e) => e.deletedAt == null || usedEquipment.contains(e.id))
      .toList();
  final usedPlaces = {
    for (final e in entries)
      if (e.placeId != null) e.placeId!,
    for (final e in equipment) e.placeId,
  };
  final usedExercises = {
    for (final e in entries) e.exerciseId,
    for (final e in equipment)
      if (e.exerciseId != null) e.exerciseId!,
  };
  List<T> kept<T extends WorkoutRecord>(List<T> records, Set<String> used) =>
      own(records)
          .where((r) => r.deletedAt == null || used.contains(r.id))
          .toList();

  return encodeTransferFile(
    TransferScope.workouts,
    profileId: profileId,
    now: now,
    arrays: {
      'places': [for (final r in kept(stored.places, usedPlaces)) r.toJson()],
      'equipment': [for (final r in equipment) r.toJson()],
      'exercises': [
        for (final r in kept(stored.exercises, usedExercises)) r.toJson(),
      ],
      'entries': [for (final r in entries) r.toJson()],
    },
  );
}

/// The records of a workouts file for [profileId], ready to merge, or a
/// [TransferFileException] listing every problem.
WorkoutRecords parseWorkoutsFile(
  String text, {
  required String profileId,
  required WorkoutRecords stored,
  required DateTime now,
}) {
  final (header, file) = decodeTransferFile(text, TransferScope.workouts);
  final foreign = header.profileId != null && header.profileId != profileId;
  final parser = _WorkoutsParser(profileId, foreign, now);
  final result = parser.parse(file, stored);
  if (parser.errors.isNotEmpty) {
    throw TransferFileException(parser.errors);
  }

  return result;
}

final class _WorkoutsParser {
  final String profileId;
  final bool foreign;
  final DateTime now;
  final List<TransferError> errors = [];

  _WorkoutsParser(this.profileId, this.foreign, this.now);

  String _map(String fileId) =>
      foreign ? foreignWorkoutId(profileId, fileId) : fileId;

  WorkoutRecords parse(Map<String, dynamic> file, WorkoutRecords stored) {
    final places = readArray(file, 'places', errors);
    final equipment = readArray(file, 'equipment', errors);
    final exercises = readArray(file, 'exercises', errors);
    final entries = readArray(file, 'entries', errors);

    final placeIds = _ids(places, stored.places);
    final equipmentIds = _ids(equipment, stored.equipment);
    final exerciseIds = _ids(exercises, stored.exercises);
    _ids(entries, stored.entries);

    return WorkoutRecords(
      places: _records(places, WorkoutPlace.fromJson, (r) {
        r.text('name', required: true);
        r.number('latitude');
        r.number('longitude');
        return {'archived_at': millis(r.time('archived_at'))};
      }),
      equipment: _records(equipment, Equipment.fromJson, (r) {
        r.text('name', required: true);
        r.choice('weight_unit', WeightUnit.values.map((unit) => unit.key));
        r.text('setup_note');
        r.text('load_note');
        return {
          'place_id': _ref(r, 'place_id', placeIds, required: true),
          'exercise_id': _ref(r, 'exercise_id', exerciseIds),
          'archived_at': millis(r.time('archived_at')),
        };
      }),
      exercises: _records(exercises, Exercise.fromJson, (r) {
        r.text('name', required: true);
        r.text('technique_note');
        r.text('reference_url');
        return {
          'muscles': _muscles(r),
          'archived_at': millis(r.time('archived_at')),
        };
      }),
      entries: _records(entries, ExerciseEntry.fromJson, (r) {
        final performedAt = r.time('performed_at', required: true);
        r.choice('status', EntryStatus.values.map((status) => status.key));
        r.text('skip_reason');
        r.text('note');
        return {
          'exercise_id': _ref(r, 'exercise_id', exerciseIds, required: true),
          'place_id': _ref(r, 'place_id', placeIds),
          'equipment_id': _ref(r, 'equipment_id', equipmentIds),
          'performed_at': millis(performedAt),
          'created_at': millis(r.time('created_at') ?? performedAt),
          'sets': [for (final set in _sets(r)) set.toJson()],
        };
      }),
    );
  }

  /// Checks ids of one array and returns the ids a reference may name: the
  /// file's and the current profile's stored ones.
  Set<String> _ids(List<RecordReader> readers, List<WorkoutRecord> stored) {
    final storedById = {for (final record in stored) record.id: record};
    final seen = <String>{};
    for (final reader in readers) {
      final id = reader.text('id', required: true);
      if (id == null) {
        continue;
      }
      if (!seen.add(id)) {
        reader.fail('id "$id" repeats in this list');
      }
      final owner = storedById[_map(id)]?.profileId;
      if (owner != null && owner != profileId) {
        reader.fail('id "$id" is used by another profile on this phone; '
            'set profile_id in the file header');
      }
    }

    return {
      for (final id in seen) _map(id),
      for (final record in stored)
        if (record.profileId == profileId) record.id,
    };
  }

  String? _ref(
    RecordReader reader,
    String key,
    Set<String> known, {
    bool required = false,
  }) {
    final value = reader.text(key, required: required);
    if (value == null) {
      return null;
    }
    final mapped = _map(value);
    if (!known.contains(mapped)) {
      reader.fail('$key "$value" is not in the file or the profile');
    }

    return mapped;
  }

  List<Map<String, dynamic>> _muscles(RecordReader reader) {
    final raw = reader.json['muscles'];
    if (raw == null) {
      return const [];
    }
    if (raw is! List) {
      reader.fail('muscles must be a list');
      return const [];
    }
    final muscles = <Map<String, dynamic>>[];
    for (final item in raw) {
      final muscle = item is Map ? item['muscle'] : null;
      final role = item is Map ? item['role'] ?? MuscleRole.primary.key : null;
      if (MuscleGroup.fromKey(muscle) == null) {
        reader.fail('muscle "$muscle" is not a known muscle group');
      } else if (MuscleRole.values.every((r) => r.key != role)) {
        reader.fail('role "$role" must be primary or secondary');
      } else {
        muscles.add({'muscle': muscle, 'role': role});
      }
    }

    return muscles;
  }

  List<ExerciseSet> _sets(RecordReader reader) {
    final raw = reader.json['sets'];
    if (raw == null) {
      return const [];
    }
    if (raw is! List) {
      reader.fail('sets must be a list');
      return const [];
    }

    final sets = <ExerciseSet>[];
    for (var i = 0; i < raw.length; i++) {
      final set = readSet(raw[i], '${reader.location} sets[$i]', errors);
      if (set != null) {
        sets.add(set);
      }
    }

    return sets;
  }

  /// Builds a record from its fields after [read] checked and normalised the
  /// type's own ones; a record with an error is left out.
  List<T> _records<T>(
    List<RecordReader> readers,
    T Function(Map<String, dynamic>) fromJson,
    Map<String, dynamic> Function(RecordReader) read,
  ) {
    final records = <T>[];
    for (final reader in readers) {
      final before = errors.length;
      final own = read(reader);
      final common = {
        'id': _map(reader.json['id'] as String? ?? ''),
        'profile_id': profileId,
        'created_at': own.containsKey('created_at')
            ? own['created_at']
            : millis(reader.time('created_at') ?? now),
        'updated_at': millis(reader.time('updated_at') ?? now),
        'deleted_at': millis(reader.time('deleted_at')),
      };
      if (errors.length == before) {
        records.add(fromJson({...reader.json, ...common, ...own}));
      }
    }

    return records;
  }
}
