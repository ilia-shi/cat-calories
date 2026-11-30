import 'package:cat_calories_core/features/workouts/domain/exercise_set.dart';

/// `32.5` and `20`, never `20.0`.
String formatNumber(double value) {
  final fixed = value.toStringAsFixed(2);

  return fixed.replaceFirst(RegExp(r'\.?0+$'), '');
}

/// `20 kg`, `20+20 kg`, `15 ?` for an unknown unit.
String formatWeight(ExerciseSet set) {
  final weight = set.weight;
  if (weight == null) {
    return '';
  }

  final one = formatNumber(weight);
  final numbers = List.filled(set.implementCount, one).join('+');

  return '$numbers ${set.weightUnit?.key ?? '?'}';
}

/// `45 s`, `3 min 30 s`, `2 min`, `1 h 5 min`. Whole seconds, rounded down.
String formatSeconds(int totalSeconds) {
  final hours = totalSeconds ~/ 3600;
  final minutes = (totalSeconds % 3600) ~/ 60;
  final seconds = totalSeconds % 60;

  final parts = <String>[
    if (hours > 0) '$hours h',
    if (minutes > 0) '$minutes min',
    if (seconds > 0 && hours == 0) '$seconds s',
  ];

  return parts.isEmpty ? '0 s' : parts.join(' ');
}

String formatRest(Duration rest) => formatSeconds(rest.inSeconds);

/// `0:05`, `1:12`, `59:59`, `1:00:00`. Whole seconds, rounded down.
String formatStopwatch(Duration elapsed) {
  final total = elapsed.inSeconds;
  final hours = total ~/ 3600;
  final minutes = (total % 3600) ~/ 60;
  final seconds = (total % 60).toString().padLeft(2, '0');
  if (hours == 0) {
    return '$minutes:$seconds';
  }

  return '$hours:${minutes.toString().padLeft(2, '0')}:$seconds';
}

/// `RIR 1–2`, `RIR 0`, `RIR 4+` with no upper bound, or empty when not judged.
String formatRir(ExerciseSet set) {
  final low = set.rirMin;
  final high = set.rirMax;
  if (low == null && high == null) {
    return '';
  }
  if (high == null) {
    return 'RIR $low+';
  }
  if (low == null || low == high) {
    return 'RIR $high';
  }

  return 'RIR $low–$high';
}

/// One line for a set, such as `L 22 × 20+20 kg · RIR 1–2`. A set without any
/// value reads `set`.
String formatSet(ExerciseSet set) {
  final pieces = <String>[];

  final reps = set.reps;
  final weight = formatWeight(set);
  final parts = set.parts;
  final repsText =
      parts != null && parts.isNotEmpty ? parts.join('/') : reps?.toString();
  if (repsText != null && weight.isNotEmpty) {
    pieces.add('$repsText × $weight');
  } else if (repsText != null) {
    pieces.add(repsText);
  } else if (weight.isNotEmpty) {
    pieces.add(weight);
  }

  final chunk = set.chunk;
  if (chunk != null) {
    pieces.add('by $chunk');
  }
  final loadNote = set.loadNote;
  if (loadNote != null) {
    pieces.add(loadNote);
  }
  final duration = set.durationSeconds;
  if (duration != null) {
    pieces.add(formatSeconds(duration));
  }
  final level = set.level;
  if (level != null) {
    pieces.add('level $level');
  }
  final heartRate = set.heartRate;
  if (heartRate != null) {
    pieces.add('$heartRate bpm');
  }
  final distance = set.distanceMeters;
  if (distance != null) {
    pieces.add('${formatNumber(distance / 1000)} km');
  }
  final kcal = set.kcal;
  if (kcal != null) {
    pieces.add('${formatNumber(kcal)} kcal');
  }
  final rir = formatRir(set);
  if (rir.isNotEmpty) {
    pieces.add(rir);
  }

  final body = pieces.isEmpty ? 'set' : pieces.join(' · ');
  final side = set.side;
  final prefix = [
    if (set.kind == SetKind.warmup) 'warm-up',
    if (side != null) side.label,
  ].join(' ');

  return prefix.isEmpty ? body : '$prefix $body';
}
