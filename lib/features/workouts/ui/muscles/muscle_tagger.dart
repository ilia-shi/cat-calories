import 'package:cat_calories/common/theme/colors.dart';
import 'package:cat_calories/common/widgets/selectable_chip.dart';
import 'package:cat_calories/features/workouts/ui/muscles/body_map.dart';
import 'package:cat_calories/features/workouts/ui/muscles/body_map_data.dart';
import 'package:cat_calories_core/features/workouts/domain/muscle_group.dart';
import 'package:flutter/material.dart';

/// One tap makes [targets] primary, a second secondary, a third clears them.
/// The step follows the first target's role; muscles this version does not
/// know are kept.
List<ExerciseMuscle> cycleMuscles(
  List<ExerciseMuscle> current,
  List<MuscleGroup> targets,
) {
  MuscleRole? roleOf(MuscleGroup muscle) {
    for (final tagged in current) {
      if (tagged.muscleKey == muscle.key) {
        return tagged.role;
      }
    }

    return null;
  }

  final next = switch (roleOf(targets.first)) {
    null => MuscleRole.primary,
    MuscleRole.primary => MuscleRole.secondary,
    MuscleRole.secondary => null,
  };
  final keys = {for (final muscle in targets) muscle.key};

  return [
    for (final tagged in current)
      if (!keys.contains(tagged.muscleKey)) tagged,
    if (next != null)
      for (final muscle in targets) ExerciseMuscle.of(muscle, next),
  ];
}

/// Muscles of an exercise, tagged on the body map or from the list.
class MuscleTagger extends StatefulWidget {
  final List<ExerciseMuscle> muscles;
  final ValueChanged<List<ExerciseMuscle>> onChanged;

  const MuscleTagger({
    super.key,
    required this.muscles,
    required this.onChanged,
  });

  @override
  State<MuscleTagger> createState() => _MuscleTaggerState();
}

class _MuscleTaggerState extends State<MuscleTagger> {
  late List<ExerciseMuscle> _muscles = widget.muscles;
  final Future<Map<BodyView, BodyViewShape>> _views = loadBodyViews();

  MuscleRole? _roleOf(MuscleGroup muscle) {
    for (final tagged in _muscles) {
      if (tagged.muscleKey == muscle.key) {
        return tagged.role;
      }
    }

    return null;
  }

  void _cycle(List<MuscleGroup> targets) {
    setState(() => _muscles = cycleMuscles(_muscles, targets));
    widget.onChanged(_muscles);
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final primary = Theme.of(context).colorScheme.primary;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 12),
        Text('Muscles: tap once for primary, twice for secondary',
            style: TextStyle(color: colors.textSecondary)),
        const SizedBox(height: 8),
        SizedBox(
          height: 260,
          child: FutureBuilder<Map<BodyView, BodyViewShape>>(
            future: _views,
            builder: (context, snapshot) {
              final views = snapshot.data;
              if (views == null) {
                return const SizedBox.shrink();
              }

              return BodyMap(
                views: views,
                colorFor: (muscles, _) {
                  final roles = muscles.map(_roleOf).whereType<MuscleRole>();
                  if (roles.contains(MuscleRole.primary)) {
                    return primary;
                  }

                  return roles.isEmpty
                      ? null
                      : colors.tintedSurface(primary, alpha: 0.4);
                },
                onRegionTap: _cycle,
              );
            },
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final muscle in MuscleGroup.values)
              SelectableChip(
                label: _roleOf(muscle) == MuscleRole.secondary
                    ? '${muscle.title} ½'
                    : muscle.title,
                selected: _roleOf(muscle) != null,
                onTap: () => _cycle([muscle]),
              ),
          ],
        ),
      ],
    );
  }
}
