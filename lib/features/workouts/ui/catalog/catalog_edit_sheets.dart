import 'package:cat_calories/features/workouts/ui/catalog/catalog_sheet_frame.dart';
import 'package:cat_calories/features/workouts/ui/muscles/muscle_tagger.dart';
import 'package:cat_calories/features/workouts/ui/workouts_cubit.dart';
import 'package:cat_calories_core/features/workouts/domain/exercise.dart';
import 'package:cat_calories_core/features/workouts/domain/muscle_group.dart';
import 'package:cat_calories_core/features/workouts/domain/workout_place.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Opens [sheet] with the screen's [WorkoutsCubit] above it.
Future<void> showWithWorkoutsCubit(BuildContext context, Widget sheet) {
  final cubit = context.read<WorkoutsCubit>();

  return showCatalogSheet(
      context, BlocProvider.value(value: cubit, child: sheet));
}

class ExerciseEditSheet extends StatefulWidget {
  final Exercise exercise;

  const ExerciseEditSheet({super.key, required this.exercise});

  static Future<void> show(BuildContext context, Exercise exercise) =>
      showWithWorkoutsCubit(context, ExerciseEditSheet(exercise: exercise));

  @override
  State<ExerciseEditSheet> createState() => _ExerciseEditSheetState();
}

class _ExerciseEditSheetState extends State<ExerciseEditSheet> {
  late final _name = TextEditingController(text: widget.exercise.name);
  late final _technique =
      TextEditingController(text: widget.exercise.techniqueNote ?? '');
  late final _link =
      TextEditingController(text: widget.exercise.referenceUrl ?? '');
  late bool _archived = widget.exercise.isArchived;
  late List<ExerciseMuscle> _muscles = widget.exercise.muscles;

  @override
  void dispose() {
    _name.dispose();
    _technique.dispose();
    _link.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_name.text.trim().isEmpty) {
      return;
    }
    final now = DateTime.now();
    await context.read<WorkoutsCubit>().saveExercise(widget.exercise
        .edited(
          name: _name.text,
          techniqueNote: _technique.text,
          referenceUrl: _link.text,
          archived: _archived,
          now: now,
        )
        .withMuscles(_muscles, now));
    if (mounted) {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return CatalogSheetFrame(
      title: 'Exercise',
      archived: _archived,
      archiveHint: 'Hidden from the picker, kept in history',
      onArchived: (value) => setState(() => _archived = value),
      onSave: _save,
      fields: [
        CatalogTextField(controller: _name, label: 'Name'),
        CatalogTextField(
          controller: _technique,
          label: 'Technique',
          hint: 'Press the back in, do not tense',
          maxLines: 4,
        ),
        CatalogTextField(controller: _link, label: 'Reference link'),
        MuscleTagger(
          muscles: _muscles,
          onChanged: (muscles) => _muscles = muscles,
        ),
      ],
    );
  }
}

class PlaceEditSheet extends StatefulWidget {
  final WorkoutPlace place;

  const PlaceEditSheet({super.key, required this.place});

  static Future<void> show(BuildContext context, WorkoutPlace place) =>
      showWithWorkoutsCubit(context, PlaceEditSheet(place: place));

  @override
  State<PlaceEditSheet> createState() => _PlaceEditSheetState();
}

class _PlaceEditSheetState extends State<PlaceEditSheet> {
  late final _name = TextEditingController(text: widget.place.name);
  late bool _archived = widget.place.isArchived;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_name.text.trim().isEmpty) {
      return;
    }
    await context.read<WorkoutsCubit>().savePlace(widget.place
        .edited(name: _name.text, archived: _archived, now: DateTime.now()));
    if (mounted) {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return CatalogSheetFrame(
      title: 'Place',
      archived: _archived,
      archiveHint: 'Hidden when picking a place',
      onArchived: (value) => setState(() => _archived = value),
      onSave: _save,
      fields: [CatalogTextField(controller: _name, label: 'Name')],
    );
  }
}
