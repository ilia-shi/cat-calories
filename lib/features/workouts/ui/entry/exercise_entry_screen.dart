import 'package:cat_calories/common/locator.dart';
import 'package:cat_calories/common/widgets/app_top_bar.dart';
import 'package:cat_calories/features/workouts/ui/entry/draft_set_card.dart';
import 'package:cat_calories/features/workouts/ui/entry/entry_header.dart';
import 'package:cat_calories/features/workouts/ui/entry/entry_sets_list.dart';
import 'package:cat_calories/features/workouts/ui/entry/entry_status_sheet.dart';
import 'package:cat_calories/features/workouts/ui/entry/exercise_entry_cubit.dart';
import 'package:cat_calories/features/workouts/ui/entry/set_edit_sheet.dart';
import 'package:cat_calories/features/workouts/ui/text_input_dialog.dart';
import 'package:cat_calories/features/workouts/ui/workouts_cubit.dart';
import 'package:cat_calories_core/features/workouts/domain/exercise.dart';
import 'package:cat_calories_core/features/workouts/domain/exercise_entry.dart';
import 'package:cat_calories_core/features/workouts/domain/workout_repository_interfaces.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Logs the sets of one exercise entry, live or from memory.
class ExerciseEntryScreen extends StatelessWidget {
  final ExerciseEntry entry;
  final bool isSaved;
  final Exercise exercise;
  final WorkoutCatalog catalog;
  final VoidCallback? onEditExercise;

  const ExerciseEntryScreen({
    super.key,
    required this.entry,
    required this.isSaved,
    required this.exercise,
    required this.catalog,
    this.onEditExercise,
  });

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => ExerciseEntryCubit(
        locator.get<ExerciseEntryRepositoryInterface>(),
        exercise,
        entry,
        isSaved: isSaved,
        defaultUnit: catalog.equipment[entry.equipmentId]?.weightUnit,
      )..load(),
      child: ExerciseEntryView(
        catalog: catalog,
        onEditExercise: onEditExercise,
      ),
    );
  }
}

class ExerciseEntryView extends StatelessWidget {
  final WorkoutCatalog catalog;
  final VoidCallback? onEditExercise;

  const ExerciseEntryView({
    super.key,
    required this.catalog,
    this.onEditExercise,
  });

  Future<void> _editSet(BuildContext context, int index) async {
    final cubit = context.read<ExerciseEntryCubit>();
    final entry = cubit.state.entry;
    final result = await SetEditSheet.show(
      context,
      set: entry.sets[index],
      day: entry.performedAt,
    );
    if (result == null) {
      return;
    }
    final set = result.set;
    if (set == null) {
      await cubit.removeSet(index);
    } else {
      await cubit.replaceSet(index, set);
    }
  }

  Future<void> _menu(BuildContext context, String action) async {
    final cubit = context.read<ExerciseEntryCubit>();
    final entry = cubit.state.entry;
    switch (action) {
      case 'status':
        final result = await EntryStatusSheet.show(context,
            status: entry.status, skipReason: entry.skipReason);
        if (result != null) {
          await cubit.setStatus(result.$1, result.$2);
        }
      case 'note':
        final note = await showTextInputDialog(context,
            title: 'Note', initial: entry.note, multiline: true);
        if (note != null) {
          await cubit.setNote(note.isEmpty ? null : note);
        }
      case 'exercise':
        onEditExercise?.call();
      case 'delete':
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: const Text('Delete this entry?'),
            content: const Text('Its sets are deleted too.'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, true),
                child: const Text('Delete'),
              ),
            ],
          ),
        );
        if (confirmed == true) {
          await cubit.delete();
        }
    }
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ExerciseEntryCubit>();

    return BlocConsumer<ExerciseEntryCubit, ExerciseEntryState>(
      listenWhen: (a, b) => b.isDeleted && !a.isDeleted,
      listener: (context, _) => Navigator.of(context).pop(),
      builder: (context, state) {
        final previous = state.previous;

        return Scaffold(
          appBar: AppTopBar(
            title: cubit.exercise.name,
            actions: [
              PopupMenuButton<String>(
                onSelected: (action) => _menu(context, action),
                itemBuilder: (_) => [
                  const PopupMenuItem(value: 'status', child: Text('Status')),
                  const PopupMenuItem(value: 'note', child: Text('Note')),
                  if (onEditExercise != null)
                    const PopupMenuItem(
                        value: 'exercise', child: Text('Edit exercise')),
                  const PopupMenuItem(value: 'delete', child: Text('Delete')),
                ],
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              EntryHeader(
                entry: state.entry,
                exercise: cubit.exercise,
                catalog: catalog,
              ),
              if (previous != null) ...[
                const SizedBox(height: 12),
                PreviousEntryCard(entry: previous),
              ],
              const SizedBox(height: 12),
              EntrySetsList(
                sets: state.entry.sets,
                onTap: (index) => _editSet(context, index),
              ),
              const SizedBox(height: 12),
              const DraftSetCard(),
            ],
          ),
        );
      },
    );
  }
}
