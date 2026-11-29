import 'dart:convert';

/// The highest file version this app reads and the one it writes.
const int transferFormatVersion = 1;

/// What one import / export file holds.
enum TransferScope {
  workouts('cat_calories.workouts', 'Workouts'),
  metrics('cat_calories.metrics', 'Metrics');

  final String format;
  final String title;

  const TransferScope(this.format, this.title);

  static TransferScope? fromFormat(Object? format) {
    for (final scope in values) {
      if (scope.format == format) {
        return scope;
      }
    }

    return null;
  }
}

/// One problem of an import file, such as
/// `entries[41] (id e-3): exercise_id "bench" is not in the file or the profile`.
final class TransferError {
  final String location;
  final String message;

  const TransferError(this.location, this.message);

  @override
  String toString() => location.isEmpty ? message : '$location: $message';
}

/// An import file that cannot be imported; nothing of it was written.
final class TransferFileException implements Exception {
  final List<TransferError> errors;

  const TransferFileException(this.errors);

  @override
  String toString() => errors.join('\n');
}

/// The header of an import file.
final class TransferHeader {
  final TransferScope scope;

  /// The profile the file was exported from; null in a hand-made file.
  final String? profileId;

  const TransferHeader(this.scope, this.profileId);
}

/// Decodes [text] and checks it is a file of [expected] this app can read.
(TransferHeader, Map<String, dynamic>) decodeTransferFile(
  String text,
  TransferScope expected,
) {
  final Object? decoded;
  try {
    decoded = jsonDecode(text);
  } on FormatException catch (e) {
    throw TransferFileException(
        [TransferError('', 'Not a JSON file: ${e.message}')]);
  }
  if (decoded is! Map<String, dynamic>) {
    throw const TransferFileException(
        [TransferError('', 'The file must hold a JSON object')]);
  }

  final format = decoded['format'];
  final scope = TransferScope.fromFormat(format);
  if (scope != expected) {
    final found = scope == null ? 'format "$format"' : 'a ${scope.title} file';
    throw TransferFileException([
      TransferError('format',
          'Expected a ${expected.title} file (${expected.format}), found $found'),
    ]);
  }

  final version = decoded['version'];
  if (version is! int || version < 1) {
    throw const TransferFileException(
        [TransferError('version', 'Must be a whole number from 1')]);
  }
  if (version > transferFormatVersion) {
    throw TransferFileException([
      TransferError('version',
          'Version $version is newer than this app reads ($transferFormatVersion); update the app'),
    ]);
  }

  final profileId = decoded['profile_id'];
  if (profileId != null && profileId is! String) {
    throw const TransferFileException(
        [TransferError('profile_id', 'Must be text')]);
  }

  return (TransferHeader(scope!, profileId as String?), decoded);
}

/// The file text: indented, because hand-made files are edited and read.
String encodeTransferFile(
  TransferScope scope, {
  required String profileId,
  required DateTime now,
  required Map<String, List<Map<String, dynamic>>> arrays,
}) =>
    const JsonEncoder.withIndent('  ').convert({
      'format': scope.format,
      'version': transferFormatVersion,
      'exported_at': now.toUtc().toIso8601String(),
      'profile_id': profileId,
      ...arrays,
    });
