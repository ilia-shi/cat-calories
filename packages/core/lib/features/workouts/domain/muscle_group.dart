enum BodyRegion {
  shoulders('Shoulders'),
  arms('Arms'),
  torso('Chest and core'),
  back('Back'),
  legs('Legs');

  final String title;

  const BodyRegion(this.title);
}

/// Finer than a body drawing can show, because the diary trains parts a coarse
/// list would merge: lateral raises and rear-delt flyes, wrist curls and
/// reverse wrist curls, the abductor machine and glute bridges.
enum MuscleGroup {
  chest('chest', 'Chest', BodyRegion.torso),
  frontDelts('front_delts', 'Front delts', BodyRegion.shoulders),
  sideDelts('side_delts', 'Side delts', BodyRegion.shoulders),
  rearDelts('rear_delts', 'Rear delts', BodyRegion.shoulders),
  biceps('biceps', 'Biceps', BodyRegion.arms),
  triceps('triceps', 'Triceps', BodyRegion.arms),
  forearmFlexors('forearm_flexors', 'Forearm flexors', BodyRegion.arms),
  forearmExtensors('forearm_extensors', 'Forearm extensors', BodyRegion.arms),
  traps('traps', 'Traps', BodyRegion.back),
  lats('lats', 'Lats', BodyRegion.back),
  upperBack('upper_back', 'Upper back', BodyRegion.back),
  lowerBack('lower_back', 'Lower back', BodyRegion.back),
  abs('abs', 'Abs', BodyRegion.torso),
  obliques('obliques', 'Obliques', BodyRegion.torso),
  glutes('glutes', 'Glutes', BodyRegion.legs),
  abductors('abductors', 'Abductors', BodyRegion.legs),
  adductors('adductors', 'Adductors', BodyRegion.legs),
  quads('quads', 'Quads', BodyRegion.legs),
  hamstrings('hamstrings', 'Hamstrings', BodyRegion.legs),
  calves('calves', 'Calves', BodyRegion.legs),
  neck('neck', 'Neck', BodyRegion.back);

  final String key;
  final String title;
  final BodyRegion region;

  const MuscleGroup(this.key, this.title, this.region);

  static MuscleGroup? fromKey(String key) {
    for (final muscle in values) {
      if (muscle.key == key) {
        return muscle;
      }
    }

    return null;
  }
}

enum MuscleRole {
  primary('primary', 1),
  secondary('secondary', 0.5);

  final String key;

  /// What one set adds to the muscle.
  final double weight;

  const MuscleRole(this.key, this.weight);

  static MuscleRole fromKey(Object? key) =>
      key == primary.key ? primary : secondary;
}

/// A muscle an exercise works. The key is kept as text, so a muscle added by a
/// newer app version survives a save here.
final class ExerciseMuscle {
  final String muscleKey;
  final MuscleRole role;

  const ExerciseMuscle(this.muscleKey, this.role);

  ExerciseMuscle.of(MuscleGroup muscle, this.role) : muscleKey = muscle.key;

  factory ExerciseMuscle.fromJson(Map<String, dynamic> json) => ExerciseMuscle(
      json['muscle'] as String, MuscleRole.fromKey(json['role']));

  Map<String, dynamic> toJson() => {'muscle': muscleKey, 'role': role.key};

  /// Null for a muscle this app version does not know.
  MuscleGroup? get muscle => MuscleGroup.fromKey(muscleKey);
}
