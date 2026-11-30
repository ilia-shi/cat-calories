import 'package:cat_calories/common/widgets/app_card.dart';
import 'package:cat_calories/features/workouts/ui/entry/exercise_entry_cubit.dart';
import 'package:cat_calories/features/workouts/ui/entry/set_editor.dart';
import 'package:cat_calories/features/workouts/ui/rest_stopwatch.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// The next set, pre-filled, and the buttons that save it.
class DraftSetCard extends StatelessWidget {
  const DraftSetCard({super.key});

  Future<void> _addBlank(BuildContext context) async {
    final cubit = context.read<ExerciseEntryCubit>();
    final result = await showDialog<(int, bool)>(
      context: context,
      builder: (_) => const _BlankSetsDialog(),
    );
    if (result != null) {
      await cubit.addBlankSets(result.$1, toFailure: result.$2);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ExerciseEntryCubit>();

    return BlocBuilder<ExerciseEntryCubit, ExerciseEntryState>(
      buildWhen: (a, b) =>
          a.draftVersion != b.draftVersion ||
          a.entry.sets != b.entry.sets ||
          a.otherLastSetAt != b.otherLastSetAt,
      builder: (context, state) {
        final sets = state.entry.sets;

        return AppCard(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Text('Set ${sets.length + 1}',
                      style: Theme.of(context).textTheme.titleSmall),
                  const SizedBox(width: 12),
                  Expanded(
                    child: RestStopwatch(
                      label: 'rest',
                      lastSetAt: state.lastSetAt,
                      now: cubit.now,
                      textAlign: TextAlign.end,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SetEditor(
                key: ValueKey(state.draftVersion),
                initial: state.draft,
                onChanged: cubit.updateDraft,
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                icon: const Icon(Icons.add),
                label: const Text('Set'),
                onPressed: cubit.addSet,
              ),
              TextButton(
                onPressed: () => _addBlank(context),
                child: const Text('Add sets without numbers'),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _BlankSetsDialog extends StatefulWidget {
  const _BlankSetsDialog();

  @override
  State<_BlankSetsDialog> createState() => _BlankSetsDialogState();
}

class _BlankSetsDialogState extends State<_BlankSetsDialog> {
  int _count = 3;
  bool _toFailure = false;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Sets without numbers'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton(
                icon: const Icon(Icons.remove),
                onPressed: _count > 1 ? () => setState(() => _count--) : null,
              ),
              Text('$_count', style: Theme.of(context).textTheme.headlineSmall),
              IconButton(
                icon: const Icon(Icons.add),
                onPressed: () => setState(() => _count++),
              ),
            ],
          ),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('To failure'),
            value: _toFailure,
            onChanged: (value) => setState(() => _toFailure = value ?? false),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, (_count, _toFailure)),
          child: const Text('Add'),
        ),
      ],
    );
  }
}
