import 'package:cat_calories/common/theme/colors.dart';
import 'package:cat_calories/common/widgets/app_card.dart';
import 'package:cat_calories/features/workouts/ui/workouts_cubit.dart';
import 'package:cat_calories_core/features/workouts/domain/exercise_entry.dart';
import 'package:cat_calories_core/features/workouts/domain/set_format.dart';
import 'package:cat_calories_core/features/workouts/domain/workout.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// One derived workout: day, time range and duration, places, and its entries
/// newest first, each with its start time.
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

  String get _timeRange {
    final time = DateFormat.Hm();
    final last = workout.lastSetAt;
    final duration = workout.duration;
    final range = last == null || last == workout.start
        ? time.format(workout.start)
        : '${time.format(workout.start)}–${time.format(last)}';

    return '$range · ${duration == null ? '—' : formatRest(duration)}';
  }

  @override
  Widget build(BuildContext context) {
    final places = [
      for (final id in workout.placeIds)
        if (catalog.places[id] != null) catalog.places[id]!.name,
    ];

    return AppCard(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(DateFormat('EEE d MMM').format(workout.day),
              style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 4),
          Wrap(
            spacing: 16,
            runSpacing: 4,
            children: [
              _Meta(icon: Icons.schedule, text: _timeRange),
              if (places.isNotEmpty)
                _Meta(icon: Icons.place_outlined, text: places.join(', ')),
            ],
          ),
          for (final entry in workout.entries.reversed)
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

class _Meta extends StatelessWidget {
  final IconData icon;
  final String text;

  const _Meta({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    final color = AppColors.of(context).textSecondary;

    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Icon(icon, size: 16, color: color),
        ),
        const SizedBox(width: 4),
        Flexible(
          child: Text(text, style: TextStyle(color: color)),
        ),
      ],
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
      minLeadingWidth: 0,
      horizontalTitleGap: 12,
      titleAlignment: ListTileTitleAlignment.titleHeight,
      onTap: onTap,
      leading: Text(
        DateFormat.Hm().format(entry.start),
        style: TextStyle(
          color: colors.textSecondary,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
      title: Text(name, style: style),
      subtitle: summary.isEmpty
          ? null
          : Text(
              summary,
              style: style.copyWith(
                  color: skipped ? colors.textTertiary : colors.textSecondary),
            ),
    );
  }
}
