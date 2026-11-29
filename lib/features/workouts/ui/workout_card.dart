import 'package:cat_calories/common/theme/colors.dart';
import 'package:cat_calories/common/widgets/app_card.dart';
import 'package:cat_calories/features/workouts/ui/workouts_cubit.dart';
import 'package:cat_calories_core/features/workouts/domain/exercise_entry.dart';
import 'package:cat_calories_core/features/workouts/domain/set_format.dart';
import 'package:cat_calories_core/features/workouts/domain/workout.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// One derived workout: day, time range, duration, places and its entries.
class WorkoutCard extends StatelessWidget {
  final Workout workout;
  final WorkoutCatalog catalog;
  final ValueChanged<ExerciseEntry> onEntryTap;

  const WorkoutCard({
    super.key,
    required this.workout,
    required this.catalog,
    required this.onEntryTap,
  });

  String get _title {
    final time = DateFormat.Hm();
    final last = workout.lastSetAt;
    final duration = workout.duration;
    final places = [
      for (final id in workout.placeIds)
        if (catalog.places[id] != null) catalog.places[id]!.name,
    ];

    return [
      DateFormat('EEE d MMM').format(workout.day),
      last == null || last == workout.start
          ? time.format(workout.start)
          : '${time.format(workout.start)}–${time.format(last)}',
      duration == null ? '—' : formatRest(duration),
      ...places,
    ].join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(_title, style: Theme.of(context).textTheme.titleSmall),
          for (final entry in workout.entries)
            _EntryRow(
              entry: entry,
              name: catalog.exercises[entry.exerciseId]?.name ?? 'Exercise',
              onTap: () => onEntryTap(entry),
            ),
        ],
      ),
    );
  }
}

class _EntryRow extends StatelessWidget {
  final ExerciseEntry entry;
  final String name;
  final VoidCallback onTap;

  const _EntryRow({
    required this.entry,
    required this.name,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final skipped = entry.status == EntryStatus.skipped;
    final notCounted = entry.status == EntryStatus.notCounted;
    final summary = skipped
        ? 'skipped${entry.skipReason == null ? '' : ': ${entry.skipReason}'}'
        : entry.sets.map(formatSet).join(' / ');
    final style = TextStyle(
      color: skipped ? colors.textTertiary : null,
      decoration: notCounted ? TextDecoration.lineThrough : null,
    );

    return ListTile(
      dense: true,
      contentPadding: EdgeInsets.zero,
      onTap: onTap,
      title: Text(name, style: style),
      subtitle: summary.isEmpty
          ? null
          : Text(
              summary,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: style.copyWith(
                  color: skipped ? colors.textTertiary : colors.textSecondary),
            ),
    );
  }
}
