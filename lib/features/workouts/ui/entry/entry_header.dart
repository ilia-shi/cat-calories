import 'package:cat_calories/common/theme/colors.dart';
import 'package:cat_calories/features/workouts/ui/workouts_cubit.dart';
import 'package:cat_calories_core/features/workouts/domain/exercise.dart';
import 'package:cat_calories_core/features/workouts/domain/exercise_entry.dart';
import 'package:flutter/material.dart';

/// Where the entry is done, how the machine is set up, the technique cue and
/// the entry's status and note.
class EntryHeader extends StatelessWidget {
  final ExerciseEntry entry;
  final Exercise exercise;
  final WorkoutCatalog catalog;

  const EntryHeader({
    super.key,
    required this.entry,
    required this.exercise,
    required this.catalog,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final text = Theme.of(context).textTheme;
    final place = catalog.places[entry.placeId];
    final equipment = catalog.equipment[entry.equipmentId];
    final where = [
      if (place != null) place.name,
      if (equipment != null) equipment.name,
      if (equipment?.setupNote != null) equipment!.setupNote!,
    ].join(' · ');
    final secondary = text.bodyMedium?.copyWith(color: colors.textSecondary);

    final status = switch (entry.status) {
      EntryStatus.done => null,
      EntryStatus.skipped =>
        'Skipped${entry.skipReason == null ? '' : ': ${entry.skipReason}'}',
      EntryStatus.notCounted => 'Not counted',
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (where.isNotEmpty) Text(where, style: secondary),
        if (equipment?.loadNote != null)
          Text(equipment!.loadNote!, style: secondary),
        if (exercise.techniqueNote != null)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(exercise.techniqueNote!,
                style: text.bodyMedium?.copyWith(fontStyle: FontStyle.italic)),
          ),
        if (exercise.referenceUrl != null)
          SelectableText(exercise.referenceUrl!, style: secondary),
        if (status != null)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(status,
                style: text.labelLarge?.copyWith(color: colors.textTertiary)),
          ),
        if (entry.note != null)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(entry.note!, style: text.bodyMedium),
          ),
      ],
    );
  }
}
