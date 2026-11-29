import 'package:uuid/uuid.dart';

const String _idNamespace = '3b9e4c1a-7f2d-4e85-a6c0-91d5e8f27b4c';

/// The id a workout record of another profile's file gets in [profileId].
/// Deterministic, so importing the same file again finds the first import.
String foreignWorkoutId(String profileId, String fileId) =>
    const Uuid().v5(_idNamespace, '$profileId|$fileId');
