import 'package:cat_calories/common/theme/colors.dart';
import 'package:cat_calories/common/widgets/app_bottom_sheet.dart';
import 'package:cat_calories/common/widgets/app_card.dart';
import 'package:cat_calories/features/workouts/ui/catalog/catalog_edit_sheets.dart';
import 'package:cat_calories/features/workouts/ui/picker/place_equipment_chips.dart';
import 'package:cat_calories/features/workouts/ui/workouts_cubit.dart';
import 'package:cat_calories_core/features/workouts/domain/exercise.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

final class ExercisePick {
  final Exercise exercise;
  final String? placeId;
  final String? equipmentId;

  const ExercisePick(this.exercise, this.placeId, this.equipmentId);
}

/// Picks or creates an exercise, with the place and equipment it is done on.
class ExercisePickerSheet extends StatefulWidget {
  const ExercisePickerSheet({super.key});

  static Future<ExercisePick?> show(BuildContext context) {
    final cubit = context.read<WorkoutsCubit>();

    return AppBottomSheet.show<ExercisePick>(
      context: context,
      isScrollControlled: true,
      shape: AppCard.squircleBorder(radius: 20, bottom: false),
      builder: (_) => BlocProvider.value(
        value: cubit,
        child: const ExercisePickerSheet(),
      ),
    );
  }

  @override
  State<ExercisePickerSheet> createState() => _ExercisePickerSheetState();
}

class _ExercisePickerSheetState extends State<ExercisePickerSheet> {
  final TextEditingController _search = TextEditingController();
  late String? _placeId =
      context.read<WorkoutsCubit>().state.catalog.lastPlaceId;
  String? _equipmentId;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _pick(Exercise exercise) {
    Navigator.pop(context, ExercisePick(exercise, _placeId, _equipmentId));
  }

  Future<void> _create(String name) async {
    final exercise = await context.read<WorkoutsCubit>().createExercise(name);
    if (mounted) {
      _pick(exercise);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final query = _search.text.trim().toLowerCase();

    return BlocBuilder<WorkoutsCubit, WorkoutsState>(
      builder: (context, state) {
        final exercises = state.catalog.pickableExercises
            .where((exercise) => exercise.name.toLowerCase().contains(query))
            .toList();
        final exact =
            exercises.any((exercise) => exercise.name.toLowerCase() == query);

        return Padding(
          padding:
              EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
          child: SafeArea(
            child: SizedBox(
              height: MediaQuery.sizeOf(context).height * 0.8,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                    child: PlaceEquipmentChips(
                      catalog: state.catalog,
                      placeId: _placeId,
                      equipmentId: _equipmentId,
                      onPlace: (id) => setState(() {
                        _placeId = id;
                        _equipmentId = null;
                      }),
                      onEquipment: (id) => setState(() => _equipmentId = id),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: TextField(
                      controller: _search,
                      autofocus: true,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(
                        prefixIcon: Icon(Icons.search),
                        hintText: 'Exercise',
                      ),
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                  Expanded(
                    child: ListView(
                      children: [
                        if (query.isNotEmpty && !exact)
                          ListTile(
                            leading: const Icon(Icons.add),
                            title: Text('Create “${_search.text.trim()}”'),
                            onTap: () => _create(_search.text),
                          ),
                        for (final exercise in exercises)
                          ListTile(
                            title: Text(exercise.name),
                            subtitle: exercise.techniqueNote == null
                                ? null
                                : Text(exercise.techniqueNote!,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style:
                                        TextStyle(color: colors.textSecondary)),
                            onTap: () => _pick(exercise),
                            onLongPress: () =>
                                ExerciseEditSheet.show(context, exercise),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
