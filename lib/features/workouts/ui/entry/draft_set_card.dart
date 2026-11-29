import 'dart:async';

import 'package:cat_calories/common/theme/colors.dart';
import 'package:cat_calories/common/widgets/app_card.dart';
import 'package:cat_calories/features/workouts/ui/entry/exercise_entry_cubit.dart';
import 'package:cat_calories/features/workouts/ui/entry/set_editor.dart';
import 'package:cat_calories_core/features/workouts/domain/set_format.dart';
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
          a.draftVersion != b.draftVersion || a.entry.sets != b.entry.sets,
      builder: (context, state) {
        final sets = state.entry.sets;
        final lastAt = sets.isEmpty ? null : sets.last.completedAt;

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
                  if (lastAt != null)
                    Expanded(child: _SinceLastSet(lastAt: lastAt)),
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

class _SinceLastSet extends StatefulWidget {
  final DateTime lastAt;

  const _SinceLastSet({required this.lastAt});

  @override
  State<_SinceLastSet> createState() => _SinceLastSetState();
}

class _SinceLastSetState extends State<_SinceLastSet> {
  late final Timer _timer =
      Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final elapsed = DateTime.now().difference(widget.lastAt);
    if (elapsed.isNegative || elapsed.inHours >= 3) {
      return const SizedBox.shrink();
    }

    return Text(
      'rest ${formatRest(elapsed)}',
      textAlign: TextAlign.end,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(color: AppColors.of(context).textSecondary),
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
