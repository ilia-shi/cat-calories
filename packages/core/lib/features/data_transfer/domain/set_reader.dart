import 'package:cat_calories_core/features/data_transfer/domain/record_reader.dart';
import 'package:cat_calories_core/features/data_transfer/domain/transfer_scope.dart';
import 'package:cat_calories_core/features/workouts/domain/exercise_set.dart';

const _wholeKeys = [
  'reps',
  'implements',
  'duration_seconds',
  'heart_rate',
  'rir_min',
  'rir_max',
  'chunk',
];
const _numberKeys = ['weight', 'distance_meters', 'kcal'];
const _textKeys = ['load_note', 'level', 'note'];

/// One set of an entry, or null when it has an error. Keys this app does not
/// know are kept, as a sync payload keeps them.
ExerciseSet? readSet(Object? raw, String location, List<TransferError> errors) {
  if (raw is! Map<String, dynamic>) {
    errors.add(TransferError(location, 'Must be an object'));
    return null;
  }
  final before = errors.length;
  final reader = RecordReader(raw, location, errors);
  for (final key in _wholeKeys) {
    reader.whole(key);
  }
  for (final key in _numberKeys) {
    reader.number(key);
  }
  for (final key in _textKeys) {
    reader.text(key);
  }
  reader.choice('side', SetSide.values.map((side) => side.key));
  reader.choice('weight_unit', WeightUnit.values.map((unit) => unit.key));
  reader.choice('kind', SetKind.values.map((kind) => kind.key));
  final parts = raw['parts'];
  if (parts != null && (parts is! List || parts.any((part) => part is! int))) {
    reader.fail('parts must be a list of whole numbers');
  }
  final completedAt = reader.time('completed_at');
  if (errors.length != before) {
    return null;
  }

  return ExerciseSet.fromJson({...raw, 'completed_at': millis(completedAt)});
}
