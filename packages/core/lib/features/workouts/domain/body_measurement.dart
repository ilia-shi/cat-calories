import 'package:cat_calories_core/features/calorie_tracking/domain/record_day.dart';
import 'package:cat_calories_core/features/workouts/domain/muscle_group.dart';
import 'package:cat_calories_core/features/workouts/domain/set_format.dart';
import 'package:cat_calories_core/features/workouts/domain/workout_record.dart';
import 'package:uuid/uuid.dart';

const String _idNamespace = '8a3c2f61-4d7e-4b9a-9c15-2e6f0b7d4a93';

enum MeasurementSide {
  left('left', 'L'),
  right('right', 'R');

  final String key;
  final String label;

  const MeasurementSide(this.key, this.label);

  static MeasurementSide? fromKey(Object? key) {
    for (final side in values) {
      if (side.key == key) {
        return side;
      }
    }

    return null;
  }
}

/// A circumference grows with fat as well as muscle, so each kind lists the
/// muscles under it and body weight lists none: it is context for all.
enum BodyMeasurementKind {
  bodyWeight('body_weight', 'Body weight', 'kg', false, []),
  waist('waist', 'Waist', 'cm', false, [MuscleGroup.abs, MuscleGroup.obliques]),
  hips(
      'hips', 'Hips', 'cm', false, [MuscleGroup.glutes, MuscleGroup.abductors]),
  chest('chest', 'Chest', 'cm', false,
      [MuscleGroup.chest, MuscleGroup.lats, MuscleGroup.upperBack]),
  shoulders('shoulders', 'Shoulders', 'cm', false,
      [MuscleGroup.frontDelts, MuscleGroup.sideDelts, MuscleGroup.rearDelts]),
  neck('neck', 'Neck', 'cm', false, [MuscleGroup.neck, MuscleGroup.traps]),
  upperArm('upper_arm', 'Upper arm', 'cm', true,
      [MuscleGroup.biceps, MuscleGroup.triceps]),
  forearm('forearm', 'Forearm', 'cm', true,
      [MuscleGroup.forearmFlexors, MuscleGroup.forearmExtensors]),
  thigh('thigh', 'Thigh', 'cm', true,
      [MuscleGroup.quads, MuscleGroup.hamstrings, MuscleGroup.adductors]),
  calf('calf', 'Calf', 'cm', true, [MuscleGroup.calves]);

  final String key;
  final String title;
  final String unit;
  final bool perSide;
  final List<MuscleGroup> muscles;

  const BodyMeasurementKind(
    this.key,
    this.title,
    this.unit,
    this.perSide,
    this.muscles,
  );

  static BodyMeasurementKind? fromKey(Object? key) {
    for (final kind in values) {
      if (kind.key == key) {
        return kind;
      }
    }

    return null;
  }

  /// The circumference over [muscle], or null when none is linked.
  static BodyMeasurementKind? linkedTo(MuscleGroup muscle) {
    for (final kind in values) {
      if (kind.muscles.contains(muscle)) {
        return kind;
      }
    }

    return null;
  }

  List<MeasurementSide?> get sides =>
      perSide ? MeasurementSide.values : const [null];
}

/// One value of one kind and side on one calendar day.
final class BodyMeasurement implements WorkoutRecord {
  /// Derived by [bodyMeasurementId], so two phones measuring the same day
  /// update one entity.
  @override
  final String id;
  @override
  final String profileId;
  final String kindKey;
  final MeasurementSide? side;

  /// A calendar date as `YYYY-MM-DD`; [id] depends on it.
  final String day;
  final double value;
  final String? note;
  @override
  final DateTime createdAt;
  @override
  final DateTime updatedAt;
  @override
  final DateTime? deletedAt;

  const BodyMeasurement({
    required this.id,
    required this.profileId,
    required this.kindKey,
    required this.side,
    required this.day,
    required this.value,
    this.note,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
  });

  /// [value] is rounded to two decimals.
  factory BodyMeasurement.create({
    required String profileId,
    required BodyMeasurementKind kind,
    required MeasurementSide? side,
    required DateTime day,
    required double value,
    String? note,
    required DateTime now,
  }) {
    final dayKey = measurementDayKey(day);

    return BodyMeasurement(
      id: bodyMeasurementId(
          profileId: profileId, kindKey: kind.key, side: side, day: dayKey),
      profileId: profileId,
      kindKey: kind.key,
      side: side,
      day: dayKey,
      value: (value * 100).roundToDouble() / 100,
      note: blankToNull(note),
      createdAt: now,
      updatedAt: now,
    );
  }

  factory BodyMeasurement.fromJson(Map<String, dynamic> json) =>
      BodyMeasurement(
        id: json['id'],
        profileId: json['profile_id']?.toString() ?? '',
        kindKey: json['kind'],
        side: MeasurementSide.fromKey(json['side']),
        day: json['day'],
        value: (json['value'] as num).toDouble(),
        note: json['note'],
        createdAt: dateFrom(json['created_at']),
        updatedAt: dateFrom(json['updated_at']),
        deletedAt: dateOrNull(json['deleted_at']),
      );

  @override
  Map<String, dynamic> toJson() => {
        'id': id,
        'profile_id': profileId,
        'kind': kindKey,
        'side': side?.key,
        'day': day,
        'value': value,
        'note': note,
        'created_at': createdAt.millisecondsSinceEpoch,
        'updated_at': updatedAt.millisecondsSinceEpoch,
        'deleted_at': millisOrNull(deletedAt),
      };

  /// Null for a kind this app version does not know.
  BodyMeasurementKind? get kind => BodyMeasurementKind.fromKey(kindKey);

  DateTime get date => DateTime.parse(day);

  bool get isDeleted => deletedAt != null;
}

String bodyMeasurementId({
  required String profileId,
  required String kindKey,
  required MeasurementSide? side,
  required String day,
}) =>
    const Uuid()
        .v5(_idNamespace, '$profileId|$kindKey|${side?.key ?? ''}|$day');

String measurementDayKey(DateTime moment) {
  final year = moment.year.toString().padLeft(4, '0');
  final month = moment.month.toString().padLeft(2, '0');
  final day = moment.day.toString().padLeft(2, '0');

  return '$year-$month-$day';
}

/// Why [value] cannot be saved for [day], or null when it can.
String? bodyMeasurementError(double value, DateTime day, DateTime now) {
  if (dayOf(day).isAfter(dayOf(now))) {
    return 'A measurement cannot be for a future day';
  }
  if (value <= 0) {
    return 'The value must be above 0';
  }

  return null;
}

/// `75.85 kg`, `31.8 cm`.
String formatMeasurement(BodyMeasurementKind kind, double value) =>
    '${formatNumber(value)} ${kind.unit}';

/// `+0.8`, `-1.2`, `±0`.
String formatMeasurementChange(double change) {
  final rounded = (change * 100).roundToDouble() / 100;
  if (rounded == 0) {
    return '±0';
  }

  return rounded > 0
      ? '+${formatNumber(rounded)}'
      : '-${formatNumber(-rounded)}';
}

/// The latest value of one kind and side, and its change since the start of a
/// period.
final class MeasurementTrend {
  final BodyMeasurement latest;

  /// Null when there is nothing earlier to compare with.
  final double? change;

  const MeasurementTrend(this.latest, this.change);
}

/// The latest value of [kind] and [side] on or before [until], compared with
/// the latest value before [since], or else the earliest value from [since]
/// on. Null when nothing was measured by [until].
MeasurementTrend? measurementTrend({
  required Iterable<BodyMeasurement> measurements,
  required BodyMeasurementKind kind,
  required MeasurementSide? side,
  required DateTime since,
  required DateTime until,
}) {
  final values = measurements
      .where((item) =>
          !item.isDeleted &&
          item.kindKey == kind.key &&
          item.side == side &&
          !item.date.isAfter(dayOf(until)))
      .toList()
    ..sort((a, b) => a.day.compareTo(b.day));
  if (values.isEmpty) {
    return null;
  }

  final latest = values.last;
  final start = dayOf(since);
  final before = values.where((item) => item.date.isBefore(start));
  final baseline = before.isNotEmpty ? before.last : values.first;
  if (identical(baseline, latest)) {
    return MeasurementTrend(latest, null);
  }

  return MeasurementTrend(latest, latest.value - baseline.value);
}
