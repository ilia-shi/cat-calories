import 'package:cat_calories_core/features/data_transfer/domain/transfer_scope.dart';
import 'package:cat_calories_core/features/data_transfer/domain/transfer_time.dart';

/// Reads the fields of one record of an import file, adding an error for each
/// bad field instead of stopping at the first.
final class RecordReader {
  final Map<String, dynamic> json;

  /// Such as `entries[41] (id e-3)`.
  final String location;
  final List<TransferError> errors;

  RecordReader(this.json, this.location, this.errors);

  void fail(String message) => errors.add(TransferError(location, message));

  String? text(String key, {bool required = false}) {
    final value = json[key];
    if (value == null) {
      if (required) {
        fail('$key is missing');
      }
      return null;
    }
    if (value is! String) {
      fail('$key must be text');
      return null;
    }
    if (required && value.trim().isEmpty) {
      fail('$key is empty');
      return null;
    }

    return value;
  }

  int? whole(String key) {
    final value = json[key];
    if (value == null || value is int) {
      return value as int?;
    }
    fail('$key must be a whole number');

    return null;
  }

  double? number(String key, {bool required = false}) {
    final value = json[key];
    if (value is num) {
      return value.toDouble();
    }
    if (value != null) {
      fail('$key must be a number');
    } else if (required) {
      fail('$key is missing');
    }

    return null;
  }

  DateTime? time(String key, {bool required = false}) {
    final value = json[key];
    if (value == null) {
      if (required) {
        fail('$key is missing');
      }
      return null;
    }
    try {
      return parseTransferTime(value);
    } on FormatException catch (e) {
      fail('$key: ${e.message}');
      return null;
    }
  }

  /// A key of [allowed], or null when absent or not allowed.
  String? choice(String key, Iterable<String> allowed) {
    final value = text(key);
    if (value != null && !allowed.contains(value)) {
      fail('$key "$value" must be one of ${allowed.join(', ')}');
      return null;
    }

    return value;
  }
}

/// The objects of array [name] of [file]; a missing array is empty.
List<RecordReader> readArray(
  Map<String, dynamic> file,
  String name,
  List<TransferError> errors,
) {
  final array = file[name];
  if (array == null) {
    return const [];
  }
  if (array is! List) {
    errors.add(TransferError(name, 'Must be a list'));
    return const [];
  }

  final readers = <RecordReader>[];
  for (var i = 0; i < array.length; i++) {
    final item = array[i];
    if (item is! Map<String, dynamic>) {
      errors.add(TransferError('$name[$i]', 'Must be an object'));
      continue;
    }
    final id = item['id'];
    final location = id is String ? '$name[$i] (id $id)' : '$name[$i]';
    readers.add(RecordReader(item, location, errors));
  }

  return readers;
}

int? millis(DateTime? moment) => moment?.millisecondsSinceEpoch;
