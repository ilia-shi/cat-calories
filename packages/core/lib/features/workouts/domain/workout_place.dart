import 'package:cat_calories_core/features/workouts/domain/workout_record.dart';

/// A gym, home or an outdoor bar. Coordinates are kept for a later increment
/// that picks the nearest place; nothing reads them yet.
final class WorkoutPlace implements WorkoutRecord {
  @override
  final String id;
  @override
  final String profileId;
  final String name;
  final double? latitude;
  final double? longitude;
  final DateTime? archivedAt;
  @override
  final DateTime createdAt;
  @override
  final DateTime updatedAt;
  @override
  final DateTime? deletedAt;

  const WorkoutPlace({
    required this.id,
    required this.profileId,
    required this.name,
    this.latitude,
    this.longitude,
    this.archivedAt,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
  });

  factory WorkoutPlace.create({
    required String profileId,
    required String name,
    required DateTime now,
  }) =>
      WorkoutPlace(
        id: newWorkoutRecordId(),
        profileId: profileId,
        name: name.trim(),
        createdAt: now,
        updatedAt: now,
      );

  factory WorkoutPlace.fromJson(Map<String, dynamic> json) => WorkoutPlace(
        id: json['id'],
        profileId: json['profile_id']?.toString() ?? '',
        name: json['name'] ?? '',
        latitude: (json['latitude'] as num?)?.toDouble(),
        longitude: (json['longitude'] as num?)?.toDouble(),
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
        'latitude': latitude,
        'longitude': longitude,
        'archived_at': millisOrNull(archivedAt),
        'created_at': createdAt.millisecondsSinceEpoch,
        'updated_at': updatedAt.millisecondsSinceEpoch,
        'deleted_at': millisOrNull(deletedAt),
      };

  bool get isArchived => archivedAt != null;

  WorkoutPlace edited({
    required String name,
    required bool archived,
    required DateTime now,
  }) =>
      WorkoutPlace(
        id: id,
        profileId: profileId,
        name: name.trim(),
        latitude: latitude,
        longitude: longitude,
        archivedAt: archived ? (archivedAt ?? now) : null,
        createdAt: createdAt,
        updatedAt: now,
        deletedAt: deletedAt,
      );
}
