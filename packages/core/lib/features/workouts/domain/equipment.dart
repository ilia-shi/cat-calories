import 'package:cat_calories_core/features/workouts/domain/exercise_set.dart';
import 'package:cat_calories_core/features/workouts/domain/workout_record.dart';

/// One machine, bar or band at one place. Machines with the same name in two
/// gyms are two rows, because their numbers do not compare.
final class Equipment implements WorkoutRecord {
  @override
  final String id;
  @override
  final String profileId;
  final String placeId;
  final String name;

  /// The exercise this equipment is usually used for, to offer it first.
  final String? exerciseId;

  /// Null when the unit on the stack is not known.
  final WeightUnit? weightUnit;

  /// Machine settings such as "pos 4/6".
  final String? setupNote;

  /// What the number on this equipment means, such as "plates per side, bar
  /// not counted".
  final String? loadNote;
  final DateTime? archivedAt;
  @override
  final DateTime createdAt;
  @override
  final DateTime updatedAt;
  @override
  final DateTime? deletedAt;

  const Equipment({
    required this.id,
    required this.profileId,
    required this.placeId,
    required this.name,
    this.exerciseId,
    this.weightUnit,
    this.setupNote,
    this.loadNote,
    this.archivedAt,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
  });

  factory Equipment.create({
    required String profileId,
    required String placeId,
    required String name,
    String? exerciseId,
    required DateTime now,
  }) =>
      Equipment(
        id: newWorkoutRecordId(),
        profileId: profileId,
        placeId: placeId,
        name: name.trim(),
        exerciseId: exerciseId,
        createdAt: now,
        updatedAt: now,
      );

  factory Equipment.fromJson(Map<String, dynamic> json) => Equipment(
        id: json['id'],
        profileId: json['profile_id']?.toString() ?? '',
        placeId: json['place_id'],
        name: json['name'] ?? '',
        exerciseId: json['exercise_id'],
        weightUnit: WeightUnit.fromKey(json['weight_unit']),
        setupNote: json['setup_note'],
        loadNote: json['load_note'],
        archivedAt: dateOrNull(json['archived_at']),
        createdAt: dateFrom(json['created_at']),
        updatedAt: dateFrom(json['updated_at']),
        deletedAt: dateOrNull(json['deleted_at']),
      );

  @override
  Map<String, dynamic> toJson() => {
        'id': id,
        'profile_id': profileId,
        'place_id': placeId,
        'name': name,
        'exercise_id': exerciseId,
        'weight_unit': weightUnit?.key,
        'setup_note': setupNote,
        'load_note': loadNote,
        'archived_at': millisOrNull(archivedAt),
        'created_at': createdAt.millisecondsSinceEpoch,
        'updated_at': updatedAt.millisecondsSinceEpoch,
        'deleted_at': millisOrNull(deletedAt),
      };

  bool get isArchived => archivedAt != null;

  Equipment edited({
    required String name,
    required WeightUnit? weightUnit,
    required String? setupNote,
    required String? loadNote,
    required bool archived,
    required DateTime now,
  }) =>
      Equipment(
        id: id,
        profileId: profileId,
        placeId: placeId,
        name: name.trim(),
        exerciseId: exerciseId,
        weightUnit: weightUnit,
        setupNote: blankToNull(setupNote),
        loadNote: blankToNull(loadNote),
        archivedAt: archived ? (archivedAt ?? now) : null,
        createdAt: createdAt,
        updatedAt: now,
        deletedAt: deletedAt,
      );
}
