import 'package:cat_calories_core/features/workouts/domain/workout_record.dart';

const double kgPerLb = 0.45359237;

enum WeightUnit {
  kg('kg'),
  lb('lb');

  final String key;

  const WeightUnit(this.key);

  static WeightUnit? fromKey(Object? key) {
    for (final unit in values) {
      if (unit.key == key) {
        return unit;
      }
    }

    return null;
  }
}

enum SetSide {
  left('left', 'L'),
  right('right', 'R'),
  both('both', 'L+R');

  final String key;
  final String label;

  const SetSide(this.key, this.label);

  static SetSide? fromKey(Object? key) {
    for (final side in values) {
      if (side.key == key) {
        return side;
      }
    }

    return null;
  }
}

enum SetKind {
  working('working'),

  /// Warm-up or calibration; later statistics leave it out.
  warmup('warmup');

  final String key;

  const SetKind(this.key);

  static SetKind fromKey(Object? key) => key == warmup.key ? warmup : working;
}

const _unset = Object();

const _knownKeys = {
  'completed_at',
  'side',
  'reps',
  'weight',
  'weight_unit',
  'implements',
  'load_note',
  'duration_seconds',
  'distance_meters',
  'level',
  'heart_rate',
  'kcal',
  'rir_min',
  'rir_max',
  'kind',
  'chunk',
  'parts',
  'note',
};

/// One set. Every value is optional: a set with none of them still says "a set
/// was done", as in "4 sets to failure".
final class ExerciseSet {
  final DateTime? completedAt;
  final SetSide? side;
  final int? reps;

  /// The number on one implement as written: one dumbbell, one plate side or
  /// one stack.
  final double? weight;

  /// Null when the unit was not known.
  final WeightUnit? weightUnit;

  /// How many implements of [weight]: `20+20kg` is 20 × 2. Null means 1.
  final int? implements;

  /// Load that is not a plain weight: a band colour, a backpack.
  final String? loadNote;
  final int? durationSeconds;
  final double? distanceMeters;

  /// A machine level as shown, such as "21/25".
  final String? level;
  final int? heartRate;
  final double? kcal;

  /// Reps in reserve as felt, a range; both null when not judged.
  final int? rirMin;
  final int? rirMax;
  final SetKind kind;

  /// Reps alternated between sides in groups of this size (`Lx2/Rx2`).
  final int? chunk;

  /// Mini-sets of a rest-pause set; [reps] holds their total.
  final List<int>? parts;
  final String? note;

  /// Keys written by a newer app version, kept so a save does not drop them.
  final Map<String, dynamic> extra;

  const ExerciseSet({
    this.completedAt,
    this.side,
    this.reps,
    this.weight,
    this.weightUnit,
    this.implements,
    this.loadNote,
    this.durationSeconds,
    this.distanceMeters,
    this.level,
    this.heartRate,
    this.kcal,
    this.rirMin,
    this.rirMax,
    this.kind = SetKind.working,
    this.chunk,
    this.parts,
    this.note,
    this.extra = const {},
  });

  factory ExerciseSet.fromJson(Map<String, dynamic> json) => ExerciseSet(
        completedAt: dateOrNull(json['completed_at']),
        side: SetSide.fromKey(json['side']),
        reps: json['reps'] as int?,
        weight: (json['weight'] as num?)?.toDouble(),
        weightUnit: WeightUnit.fromKey(json['weight_unit']),
        implements: json['implements'] as int?,
        loadNote: json['load_note'],
        durationSeconds: json['duration_seconds'] as int?,
        distanceMeters: (json['distance_meters'] as num?)?.toDouble(),
        level: json['level'],
        heartRate: json['heart_rate'] as int?,
        kcal: (json['kcal'] as num?)?.toDouble(),
        rirMin: json['rir_min'] as int?,
        rirMax: json['rir_max'] as int?,
        kind: SetKind.fromKey(json['kind']),
        chunk: json['chunk'] as int?,
        parts: (json['parts'] as List?)?.map((part) => part as int).toList(),
        note: json['note'],
        extra: {
          for (final entry in json.entries)
            if (!_knownKeys.contains(entry.key)) entry.key: entry.value,
        },
      );

  /// Null values are left out to keep the entry payload small.
  Map<String, dynamic> toJson() {
    final known = <String, dynamic>{
      'completed_at': millisOrNull(completedAt),
      'side': side?.key,
      'reps': reps,
      'weight': weight,
      'weight_unit': weightUnit?.key,
      'implements': implements,
      'load_note': loadNote,
      'duration_seconds': durationSeconds,
      'distance_meters': distanceMeters,
      'level': level,
      'heart_rate': heartRate,
      'kcal': kcal,
      'rir_min': rirMin,
      'rir_max': rirMax,
      'kind': kind.key,
      'chunk': chunk,
      'parts': parts,
      'note': note,
    }..removeWhere((_, value) => value == null);

    return {...extra, ...known};
  }

  /// True when the set carries no value at all.
  bool get isBlank =>
      reps == null &&
      weight == null &&
      loadNote == null &&
      durationSeconds == null &&
      distanceMeters == null &&
      level == null &&
      heartRate == null &&
      kcal == null &&
      rirMin == null &&
      rirMax == null &&
      parts == null;

  int get implementCount => implements ?? 1;

  /// Weight × implements, in the unit it was entered in.
  double? get totalWeight => weight == null ? null : weight! * implementCount;

  /// Null when there is no weight or its unit is unknown.
  double? get totalWeightKg {
    final total = totalWeight;
    if (total == null || weightUnit == null) {
      return null;
    }

    return weightUnit == WeightUnit.lb ? total * kgPerLb : total;
  }

  bool get isToFailure => rirMax == 0;

  ExerciseSet copyWith({
    Object? completedAt = _unset,
    Object? side = _unset,
    Object? reps = _unset,
    Object? weight = _unset,
    Object? weightUnit = _unset,
    Object? implements = _unset,
    Object? loadNote = _unset,
    Object? durationSeconds = _unset,
    Object? distanceMeters = _unset,
    Object? level = _unset,
    Object? heartRate = _unset,
    Object? kcal = _unset,
    Object? rirMin = _unset,
    Object? rirMax = _unset,
    SetKind? kind,
    Object? chunk = _unset,
    Object? parts = _unset,
    Object? note = _unset,
  }) =>
      ExerciseSet(
        completedAt:
            completedAt == _unset ? this.completedAt : completedAt as DateTime?,
        side: side == _unset ? this.side : side as SetSide?,
        reps: reps == _unset ? this.reps : reps as int?,
        weight: weight == _unset ? this.weight : weight as double?,
        weightUnit:
            weightUnit == _unset ? this.weightUnit : weightUnit as WeightUnit?,
        implements: implements == _unset ? this.implements : implements as int?,
        loadNote: loadNote == _unset ? this.loadNote : loadNote as String?,
        durationSeconds: durationSeconds == _unset
            ? this.durationSeconds
            : durationSeconds as int?,
        distanceMeters: distanceMeters == _unset
            ? this.distanceMeters
            : distanceMeters as double?,
        level: level == _unset ? this.level : level as String?,
        heartRate: heartRate == _unset ? this.heartRate : heartRate as int?,
        kcal: kcal == _unset ? this.kcal : kcal as double?,
        rirMin: rirMin == _unset ? this.rirMin : rirMin as int?,
        rirMax: rirMax == _unset ? this.rirMax : rirMax as int?,
        kind: kind ?? this.kind,
        chunk: chunk == _unset ? this.chunk : chunk as int?,
        parts: parts == _unset ? this.parts : parts as List<int>?,
        note: note == _unset ? this.note : note as String?,
        extra: extra,
      );
}
