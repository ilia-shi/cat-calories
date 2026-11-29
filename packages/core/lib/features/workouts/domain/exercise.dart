import 'package:cat_calories_core/features/workouts/domain/muscle_group.dart';
import 'package:cat_calories_core/features/workouts/domain/workout_record.dart';

/// A movement in the catalog, such as "Lat pulldown, reverse grip". The same
/// movement on machines of different gyms is one exercise with several
/// equipment rows.
final class Exercise implements WorkoutRecord {
  @override
  final String id;
  @override
  final String profileId;
  final String name;
  final String? techniqueNote;
  final String? referenceUrl;

  /// Optional; an untagged exercise counts as "no muscle group".
  final List<ExerciseMuscle> muscles;
  final DateTime? archivedAt;
  @override
  final DateTime createdAt;
  @override
  final DateTime updatedAt;
  @override
  final DateTime? deletedAt;

  const Exercise({
    required this.id,
    required this.profileId,
    required this.name,
    this.techniqueNote,
    this.referenceUrl,
    this.muscles = const [],
    this.archivedAt,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
  });

  factory Exercise.create({
    required String profileId,
    required String name,
    required DateTime now,
  }) =>
      Exercise(
        id: newWorkoutRecordId(),
        profileId: profileId,
        name: name.trim(),
        createdAt: now,
        updatedAt: now,
      );

  factory Exercise.fromJson(Map<String, dynamic> json) => Exercise(
        id: json['id'],
        profileId: json['profile_id']?.toString() ?? '',
        name: json['name'] ?? '',
        techniqueNote: json['technique_note'],
        referenceUrl: json['reference_url'],
        muscles: [
          for (final muscle in (json['muscles'] as List?) ?? const [])
            ExerciseMuscle.fromJson(Map<String, dynamic>.from(muscle as Map)),
        ],
        archivedAt: dateOrNull(json['archived_at']),
        createdAt: dateFrom(json['created_at']),
        updatedAt: dateFrom(json['updated_at']),
        deletedAt: dateOrNull(json['deleted_at']),
      );

  @override
  Map<String, dynamic> toJson() => {
        'id': id,
        'profile_id': profileId,
        'name': name,
        'technique_note': techniqueNote,
        'reference_url': referenceUrl,
        'muscles': [for (final muscle in muscles) muscle.toJson()],
        'archived_at': millisOrNull(archivedAt),
        'created_at': createdAt.millisecondsSinceEpoch,
        'updated_at': updatedAt.millisecondsSinceEpoch,
        'deleted_at': millisOrNull(deletedAt),
      };

  bool get isArchived => archivedAt != null;

  Exercise edited({
    required String name,
    required String? techniqueNote,
    required String? referenceUrl,
    required bool archived,
    required DateTime now,
  }) =>
      Exercise(
        id: id,
        profileId: profileId,
        name: name.trim(),
        techniqueNote: blankToNull(techniqueNote),
        referenceUrl: blankToNull(referenceUrl),
        muscles: muscles,
        archivedAt: archived ? (archivedAt ?? now) : null,
        createdAt: createdAt,
        updatedAt: now,
        deletedAt: deletedAt,
      );

  Exercise withMuscles(List<ExerciseMuscle> muscles, DateTime now) => Exercise(
        id: id,
        profileId: profileId,
        name: name,
        techniqueNote: techniqueNote,
        referenceUrl: referenceUrl,
        muscles: muscles,
        archivedAt: archivedAt,
        createdAt: createdAt,
        updatedAt: now,
        deletedAt: deletedAt,
      );

  /// The role of [muscle] in this exercise, or null when it is not tagged.
  MuscleRole? roleOf(MuscleGroup muscle) {
    for (final tagged in muscles) {
      if (tagged.muscleKey == muscle.key) {
        return tagged.role;
      }
    }

    return null;
  }

  /// Known muscles only.
  bool get hasKnownMuscles => muscles.any((tagged) => tagged.muscle != null);
}
