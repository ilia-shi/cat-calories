import 'package:uuid/uuid.dart';

/// A synced, profile-scoped row of the workout diary.
abstract interface class WorkoutRecord {
  String get id;
  String get profileId;
  DateTime get createdAt;
  DateTime get updatedAt;

  /// A soft delete, because Syncer never pushes a deletion from the phone.
  DateTime? get deletedAt;

  Map<String, dynamic> toJson();
}

String newWorkoutRecordId() => const Uuid().v4();

int? millisOrNull(DateTime? moment) => moment?.millisecondsSinceEpoch;

DateTime? dateOrNull(Object? millis) =>
    millis == null ? null : DateTime.fromMillisecondsSinceEpoch(millis as int);

DateTime dateFrom(Object? millis) =>
    DateTime.fromMillisecondsSinceEpoch(millis as int);

/// Text a user left empty is stored as null, not as an empty string.
String? blankToNull(String? text) {
  final trimmed = text?.trim();

  return trimmed == null || trimmed.isEmpty ? null : trimmed;
}
