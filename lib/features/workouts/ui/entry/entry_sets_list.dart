import 'package:cat_calories/common/theme/colors.dart';
import 'package:cat_calories/common/widgets/app_card.dart';
import 'package:cat_calories_core/features/workouts/domain/exercise_entry.dart';
import 'package:cat_calories_core/features/workouts/domain/exercise_set.dart';
import 'package:cat_calories_core/features/workouts/domain/set_format.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// The previous entry of the exercise, to repeat or beat.
class PreviousEntryCard extends StatelessWidget {
  final ExerciseEntry entry;

  const PreviousEntryCard({super.key, required this.entry});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final text = Theme.of(context).textTheme;

    return AppCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Last time · ${DateFormat('EEE d MMM').format(entry.start)}',
            style: text.labelLarge?.copyWith(color: colors.textSecondary),
          ),
          const SizedBox(height: 4),
          if (entry.sets.isEmpty)
            Text('No sets', style: TextStyle(color: colors.textTertiary)),
          for (final set in entry.sets)
            Text(formatSet(set), style: text.bodyMedium),
          if (entry.note != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(entry.note!,
                  style: text.bodySmall?.copyWith(color: colors.textSecondary)),
            ),
        ],
      ),
    );
  }
}

/// Today's sets with their time and the rest before each.
class EntrySetsList extends StatelessWidget {
  final List<ExerciseSet> sets;
  final void Function(int index) onTap;

  const EntrySetsList({super.key, required this.sets, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < sets.length; i++)
          _SetTile(
            number: i + 1,
            set: sets[i],
            previous: i == 0 ? null : sets[i - 1],
            onTap: () => onTap(i),
          ),
      ],
    );
  }
}

class _SetTile extends StatelessWidget {
  final int number;
  final ExerciseSet set;
  final ExerciseSet? previous;
  final VoidCallback onTap;

  const _SetTile({
    required this.number,
    required this.set,
    required this.previous,
    required this.onTap,
  });

  String? get _rest {
    final at = set.completedAt;
    final before = previous?.completedAt;
    if (at == null || before == null || at.isBefore(before)) {
      return null;
    }

    return '+${formatRest(at.difference(before))}';
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final time = set.completedAt;
    final details = [
      if (time != null) DateFormat.Hm().format(time),
      if (_rest != null) _rest!,
    ].join('  ');

    return ListTile(
      dense: true,
      contentPadding: EdgeInsets.zero,
      onTap: onTap,
      leading: CircleAvatar(
        radius: 14,
        backgroundColor: colors.surfaceSubtle,
        child: Text('$number',
            style: TextStyle(fontSize: 12, color: colors.textPrimary)),
      ),
      title: Text(formatSet(set)),
      subtitle: set.note == null ? null : Text(set.note!),
      trailing: details.isEmpty
          ? null
          : Text(details, style: TextStyle(color: colors.textSecondary)),
    );
  }
}
