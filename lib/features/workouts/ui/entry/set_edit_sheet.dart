import 'package:cat_calories/common/widgets/app_bottom_sheet.dart';
import 'package:cat_calories/common/widgets/app_card.dart';
import 'package:cat_calories/features/workouts/ui/entry/set_editor.dart';
import 'package:cat_calories_core/features/workouts/domain/exercise_set.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// What the user did with a saved set: a changed set, or null to delete it.
final class SetEditResult {
  final ExerciseSet? set;

  const SetEditResult.saved(ExerciseSet this.set);

  const SetEditResult.deleted() : set = null;
}

/// Edits a saved set, including its time, or deletes it.
class SetEditSheet extends StatefulWidget {
  final ExerciseSet set;

  /// The day a set without a time gets when the user gives it one.
  final DateTime day;

  const SetEditSheet({super.key, required this.set, required this.day});

  static Future<SetEditResult?> show(
    BuildContext context, {
    required ExerciseSet set,
    required DateTime day,
  }) {
    return AppBottomSheet.show<SetEditResult>(
      context: context,
      isScrollControlled: true,
      shape: AppCard.squircleBorder(radius: 20, bottom: false),
      builder: (_) => SetEditSheet(set: set, day: day),
    );
  }

  @override
  State<SetEditSheet> createState() => _SetEditSheetState();
}

class _SetEditSheetState extends State<SetEditSheet> {
  late ExerciseSet _set = widget.set;

  Future<void> _pickTime() async {
    final base = _set.completedAt ?? widget.day;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_set.completedAt ?? DateTime.now()),
    );
    if (picked == null) {
      return;
    }

    setState(() => _set = _set.copyWith(
          completedAt: DateTime(
              base.year, base.month, base.day, picked.hour, picked.minute),
        ));
  }

  @override
  Widget build(BuildContext context) {
    final time = _set.completedAt;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Edit set', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 12),
              SetEditor(
                initial: widget.set,
                onChanged: (set) =>
                    _set = set.copyWith(completedAt: _set.completedAt),
              ),
              Row(
                children: [
                  TextButton.icon(
                    icon: const Icon(Icons.schedule),
                    label: Text(time == null
                        ? 'No time'
                        : DateFormat('d MMM HH:mm').format(time)),
                    onPressed: _pickTime,
                  ),
                  if (time != null)
                    TextButton(
                      onPressed: () => setState(
                          () => _set = _set.copyWith(completedAt: null)),
                      child: const Text('Clear time'),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  TextButton(
                    onPressed: () =>
                        Navigator.pop(context, const SetEditResult.deleted()),
                    child: const Text('Delete set'),
                  ),
                  const Spacer(),
                  FilledButton(
                    onPressed: () =>
                        Navigator.pop(context, SetEditResult.saved(_set)),
                    child: const Text('Save'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
