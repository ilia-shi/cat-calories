import 'package:cat_calories_core/features/data_transfer/domain/record_reader.dart';
import 'package:cat_calories_core/features/data_transfer/domain/transfer_scope.dart';
import 'package:cat_calories_core/features/data_transfer/domain/transfer_time.dart';
import 'package:cat_calories_core/features/metrics/domain/day_metric.dart';
import 'package:cat_calories_core/features/metrics/domain/day_metric_entry.dart';
import 'package:cat_calories_core/features/workouts/domain/body_measurement.dart';

/// Metric records of one file, or the stored ones of every profile.
final class MetricRecords {
  final List<DayMetricEntry> dayMetrics;
  final List<BodyMeasurement> bodyMeasurements;

  const MetricRecords({
    this.dayMetrics = const [],
    this.bodyMeasurements = const [],
  });
}

/// Live day metrics and body measurements of [profileId], oldest day first.
String buildMetricsFile(
  MetricRecords stored, {
  required String profileId,
  required DateTime now,
}) {
  final metrics = stored.dayMetrics
      .where((m) => m.profileId == profileId && m.deletedAt == null)
      .toList()
    ..sort((a, b) => a.day.compareTo(b.day));
  final measurements = stored.bodyMeasurements
      .where((m) => m.profileId == profileId && m.deletedAt == null)
      .toList()
    ..sort((a, b) => a.day.compareTo(b.day));

  return encodeTransferFile(
    TransferScope.metrics,
    profileId: profileId,
    now: now,
    arrays: {
      'day_metrics': [for (final m in metrics) m.toJson()],
      'body_measurements': [for (final m in measurements) m.toJson()],
    },
  );
}

/// The records of a metrics file for [profileId], with ids derived from it,
/// or a [TransferFileException] listing every problem.
MetricRecords parseMetricsFile(
  String text, {
  required String profileId,
  required DateTime now,
}) {
  final (_, file) = decodeTransferFile(text, TransferScope.metrics);
  final errors = <TransferError>[];
  final seen = <String, String>{};

  void unique(RecordReader reader, String id) {
    final first = seen[id];
    if (first != null) {
      reader.fail('the same value is already given in $first');
    }
    seen[id] = reader.location;
  }

  final dayMetrics = <DayMetricEntry>[];
  for (final r in readArray(file, 'day_metrics', errors)) {
    final before = errors.length;
    final key = r.choice('metric_key', DayMetric.values.map((m) => m.key));
    if (key == null && r.json['metric_key'] == null) {
      r.fail('metric_key is missing');
    }
    final day = _day(r);
    final value = r.number('value', required: true);
    final source = r.text('source') ?? manualMetricSource;
    final note = r.text('note');
    final times = _Times(r, now);
    final metric = key == null ? null : DayMetric.fromKey(key);
    if (metric != null && day != null && value != null) {
      if (value != value.roundToDouble()) {
        r.fail('value of ${metric.key} must be a whole number');
      } else {
        _check(r, dayMetricError(metric, value, DateTime.parse(day), now));
      }
    }
    if (errors.length != before) {
      continue;
    }
    final id = dayMetricEntryId(
        profileId: profileId, metricKey: key!, day: day!, source: source);
    unique(r, id);
    dayMetrics.add(DayMetricEntry(
      id: id,
      profileId: profileId,
      metricKey: key,
      day: day,
      value: value!,
      source: source,
      note: note,
      createdAt: times.created,
      updatedAt: times.updated,
      deletedAt: times.deleted,
    ));
  }

  final measurements = <BodyMeasurement>[];
  for (final r in readArray(file, 'body_measurements', errors)) {
    final before = errors.length;
    final kindKey =
        r.choice('kind', BodyMeasurementKind.values.map((k) => k.key));
    if (kindKey == null && r.json['kind'] == null) {
      r.fail('kind is missing');
    }
    final kind = BodyMeasurementKind.fromKey(kindKey);
    final sideKey = r.choice('side', MeasurementSide.values.map((s) => s.key));
    final side = MeasurementSide.fromKey(sideKey);
    if (kind != null &&
        kind.perSide &&
        side == null &&
        r.json['side'] == null) {
      r.fail('side is required for ${kind.key}: left or right');
    }
    if (kind != null && !kind.perSide && r.json['side'] != null) {
      r.fail('${kind.key} has no side');
    }
    final day = _day(r);
    final raw = r.number('value', required: true);
    final value = raw == null ? null : (raw * 100).roundToDouble() / 100;
    final note = r.text('note');
    final times = _Times(r, now);
    if (value != null && day != null) {
      _check(r, bodyMeasurementError(value, DateTime.parse(day), now));
    }
    if (errors.length != before) {
      continue;
    }
    final id = bodyMeasurementId(
        profileId: profileId, kindKey: kindKey!, side: side, day: day!);
    unique(r, id);
    measurements.add(BodyMeasurement(
      id: id,
      profileId: profileId,
      kindKey: kindKey,
      side: side,
      day: day,
      value: value!,
      note: note,
      createdAt: times.created,
      updatedAt: times.updated,
      deletedAt: times.deleted,
    ));
  }

  if (errors.isNotEmpty) {
    throw TransferFileException(errors);
  }

  return MetricRecords(dayMetrics: dayMetrics, bodyMeasurements: measurements);
}

String? _day(RecordReader reader) {
  final day = reader.json['day'];
  if (day == null) {
    reader.fail('day is missing');
    return null;
  }
  if (!isTransferDay(day)) {
    reader.fail('day "$day" must be a date as YYYY-MM-DD');
    return null;
  }

  return day as String;
}

void _check(RecordReader reader, String? error) {
  if (error != null) {
    reader.fail(error);
  }
}

final class _Times {
  final DateTime created;
  final DateTime updated;
  final DateTime? deleted;

  _Times._(this.created, this.updated, this.deleted);

  factory _Times(RecordReader reader, DateTime now) => _Times._(
        reader.time('created_at') ?? now,
        reader.time('updated_at') ?? now,
        reader.time('deleted_at'),
      );
}
