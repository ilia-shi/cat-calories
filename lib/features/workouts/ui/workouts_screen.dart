import 'package:cat_calories/app/state/home_bloc.dart';
import 'package:cat_calories/app/state/home_state.dart';
import 'package:cat_calories/common/locator.dart';
import 'package:cat_calories/common/theme/colors.dart';
import 'package:cat_calories/common/widgets/app_floating_action_button.dart';
import 'package:cat_calories/common/widgets/app_top_bar.dart';
import 'package:cat_calories/features/workouts/ui/catalog/catalog_edit_sheets.dart';
import 'package:cat_calories/features/workouts/ui/entry/exercise_entry_screen.dart';
import 'package:cat_calories/features/workouts/ui/picker/exercise_picker_sheet.dart';
import 'package:cat_calories/features/workouts/ui/rest_stopwatch.dart';
import 'package:cat_calories/features/workouts/ui/workout_card.dart';
import 'package:cat_calories/features/workouts/ui/workouts_cubit.dart';
import 'package:cat_calories_core/features/workouts/domain/exercise_entry.dart';
import 'package:cat_calories_core/features/workouts/domain/workout.dart';
import 'package:cat_calories_core/features/workouts/domain/workout_repository_interfaces.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class WorkoutsScreen extends StatelessWidget {
  const WorkoutsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<HomeBloc, AbstractHomeState>(
      buildWhen: (previous, current) => current is HomeFetched,
      builder: (context, state) {
        if (state is! HomeFetched) {
          return const Scaffold(
            appBar: AppTopBar(title: 'Workouts'),
            body: Center(child: CircularProgressIndicator()),
          );
        }

        return BlocProvider(
          key: ValueKey(state.activeProfile.id),
          create: (_) => WorkoutsCubit(
            locator.get<ExerciseEntryRepositoryInterface>(),
            locator.get<ExerciseRepositoryInterface>(),
            locator.get<WorkoutPlaceRepositoryInterface>(),
            locator.get<EquipmentRepositoryInterface>(),
            state.activeProfile.id!,
          )..load(),
          child: const WorkoutsView(),
        );
      },
    );
  }
}

class WorkoutsView extends StatelessWidget {
  const WorkoutsView({super.key});

  Future<void> _open(
    BuildContext context,
    ExerciseEntry entry, {
    required bool isSaved,
  }) async {
    final cubit = context.read<WorkoutsCubit>();
    final exercise = cubit.state.catalog.exercises[entry.exerciseId];
    if (exercise == null) {
      return;
    }

    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => ExerciseEntryScreen(
        entry: entry,
        isSaved: isSaved,
        exercise: exercise,
        catalog: cubit.state.catalog,
        onEditExercise: () => ExerciseEditSheet.show(context, exercise),
      ),
    ));
    await cubit.load();
  }

  Future<void> _add(BuildContext context) async {
    final cubit = context.read<WorkoutsCubit>();
    final pick = await ExercisePickerSheet.show(context);
    if (pick == null || !context.mounted) {
      return;
    }

    final entry = ExerciseEntry.create(
      profileId: cubit.profileId,
      exerciseId: pick.exercise.id,
      placeId: pick.placeId,
      equipmentId: pick.equipmentId,
      now: DateTime.now(),
    );
    await _open(context, entry, isSaved: false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const AppTopBar(title: 'Workouts'),
      floatingActionButton: AppFloatingActionButton(
        tooltip: 'Add exercise',
        onPressed: () => _add(context),
        child: const Icon(Icons.add),
      ),
      body: BlocBuilder<WorkoutsCubit, WorkoutsState>(
        builder: (context, state) {
          if (state.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state.workouts.isEmpty) {
            return const _EmptyDiary();
          }

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
            children: [
              RestStopwatch(
                label: 'since last set',
                lastSetAt: latestSetAt(state.catalog.entries),
                now: context.read<WorkoutsCubit>().now,
                padding: const EdgeInsets.only(bottom: 12),
              ),
              for (final (index, workout) in state.workouts.indexed)
                Padding(
                  padding: EdgeInsets.only(top: index == 0 ? 0 : 12),
                  child: WorkoutCard(
                    workout: workout,
                    catalog: state.catalog,
                    onEntryTap: (entry) => _open(context, entry, isSaved: true),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _EmptyDiary extends StatelessWidget {
  const _EmptyDiary();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Text(
          'No workouts yet. Tap + and pick an exercise; '
          'sets are timed as you add them.',
          textAlign: TextAlign.center,
          style: TextStyle(color: AppColors.of(context).textSecondary),
        ),
      ),
    );
  }
}
