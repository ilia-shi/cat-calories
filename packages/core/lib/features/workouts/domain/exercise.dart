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
        archivedAt: archived ? (archivedAt ?? now) : null,
        createdAt: createdAt,
        updatedAt: now,
        deletedAt: deletedAt,
      );
}
