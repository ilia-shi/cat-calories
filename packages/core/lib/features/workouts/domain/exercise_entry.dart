import 'package:cat_calories_core/features/workouts/domain/exercise_set.dart';
import 'package:cat_calories_core/features/workouts/domain/workout_record.dart';

enum EntryStatus {
  done('done'),

  /// Not done: the machine was busy or broken, no time.
  skipped('skipped'),

  /// Done, but not to be counted, such as with a wrong technique.
  notCounted('not_counted');

  final String key;

  const EntryStatus(this.key);

  static EntryStatus fromKey(Object? key) {
    for (final status in values) {
      if (status.key == key) {
        return status;
      }
    }

    return done;
  }
}

const _unset = Object();

/// One exercise done once, with its sets. There is no workout entity: workouts
/// are derived from entries by [groupWorkouts].
final class ExerciseEntry implements WorkoutRecord {
  @override
  final String id;
  @override
  final String profileId;
  final String exerciseId;
  final String? placeId;
  final String? equipmentId;

  /// When the entry was started; the first set's time when sets have times.
  final DateTime performedAt;
  final EntryStatus status;
  final String? skipReason;
  final String? note;
  final List<ExerciseSet> sets;
  @override
  final DateTime createdAt;
  @override
  final DateTime updatedAt;
  @override
  final DateTime? deletedAt;

  const ExerciseEntry({
    required this.id,
    required this.profileId,
    required this.exerciseId,
    this.placeId,
    this.equipmentId,
    required this.performedAt,
    this.status = EntryStatus.done,
    this.skipReason,
    this.note,
    this.sets = const [],
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
  });

  factory ExerciseEntry.create({
    required String profileId,
    required String exerciseId,
    String? placeId,
    String? equipmentId,
    required DateTime now,
  }) =>
      ExerciseEntry(
        id: newWorkoutRecordId(),
        profileId: profileId,
        exerciseId: exerciseId,
        placeId: placeId,
        equipmentId: equipmentId,
        performedAt: now,
        createdAt: now,
        updatedAt: now,
      );

  /// Accepts sets as a list (sync payload) or as `sets_json` text (table row).
  factory ExerciseEntry.fromJson(Map<String, dynamic> json) {
    final rawSets = json['sets'] ?? const [];

    return ExerciseEntry(
      id: json['id'],
      profileId: json['profile_id']?.toString() ?? '',
      exerciseId: json['exercise_id'],
      placeId: json['place_id'],
      equipmentId: json['equipment_id'],
      performedAt: dateFrom(json['performed_at']),
      status: EntryStatus.fromKey(json['status']),
      skipReason: json['skip_reason'],
      note: json['note'],
      sets: [
        for (final set in rawSets as List)
          ExerciseSet.fromJson(Map<String, dynamic>.from(set as Map)),
      ],
      createdAt: dateFrom(json['created_at']),
      updatedAt: dateFrom(json['updated_at']),
      deletedAt: dateOrNull(json['deleted_at']),
    );
  }

  @override
  Map<String, dynamic> toJson() => {
        'id': id,
        'profile_id': profileId,
        'exercise_id': exerciseId,
        'place_id': placeId,
        'equipment_id': equipmentId,
        'performed_at': performedAt.millisecondsSinceEpoch,
        'status': status.key,
        'skip_reason': skipReason,
        'note': note,
        'sets': [for (final set in sets) set.toJson()],
        'created_at': createdAt.millisecondsSinceEpoch,
        'updated_at': updatedAt.millisecondsSinceEpoch,
        'deleted_at': millisOrNull(deletedAt),
      };

  bool get isDeleted => deletedAt != null;

  /// The first set's time, or [performedAt] when no set has one.
  DateTime get start {
    DateTime? first;
    for (final set in sets) {
      final time = set.completedAt;
      if (time != null && (first == null || time.isBefore(first))) {
        first = time;
      }
    }

    return first ?? performedAt;
  }

  /// The last set's time, or [performedAt] when no set has one.
  DateTime get end {
    DateTime? last;
    for (final set in sets) {
      final time = set.completedAt;
      if (time != null && (last == null || time.isAfter(last))) {
        last = time;
      }
    }

    return last ?? performedAt;
  }

  ExerciseEntry copyWith({
    Object? placeId = _unset,
    Object? equipmentId = _unset,
    DateTime? performedAt,
    EntryStatus? status,
    Object? skipReason = _unset,
    Object? note = _unset,
    List<ExerciseSet>? sets,
    required DateTime now,
  }) =>
      ExerciseEntry(
        id: id,
        profileId: profileId,
        exerciseId: exerciseId,
        placeId: placeId == _unset ? this.placeId : placeId as String?,
        equipmentId:
            equipmentId == _unset ? this.equipmentId : equipmentId as String?,
        performedAt: performedAt ?? this.performedAt,
        status: status ?? this.status,
        skipReason:
            skipReason == _unset ? this.skipReason : skipReason as String?,
        note: note == _unset ? this.note : note as String?,
        sets: sets ?? this.sets,
        createdAt: createdAt,
        updatedAt: now,
        deletedAt: deletedAt,
      );
}
