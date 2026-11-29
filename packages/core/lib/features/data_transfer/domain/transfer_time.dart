/// A time of an import file: milliseconds since 1970 or ISO 8601, local time
/// when the text has no offset. Cut to whole milliseconds, as stored, so a
/// round trip compares equal.
DateTime parseTransferTime(Object? value) {
  final DateTime parsed;
  if (value is int) {
    parsed = DateTime.fromMillisecondsSinceEpoch(value);
  } else if (value is String) {
    final iso = DateTime.tryParse(value.trim());
    if (iso == null) {
      throw FormatException('"$value" is not a time');
    }
    parsed = iso;
  } else {
    throw FormatException('$value is not a time');
  }

  return DateTime.fromMillisecondsSinceEpoch(parsed.millisecondsSinceEpoch);
}

final _dayPattern = RegExp(r'^\d{4}-\d{2}-\d{2}$');

/// True for a real calendar date written as `YYYY-MM-DD`.
bool isTransferDay(Object? value) {
  if (value is! String || !_dayPattern.hasMatch(value)) {
    return false;
  }
  final date = DateTime.parse(value);
  final back = '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';

  return back == value;
}
