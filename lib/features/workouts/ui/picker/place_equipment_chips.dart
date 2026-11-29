import 'package:cat_calories/common/theme/colors.dart';
import 'package:cat_calories/common/widgets/selectable_chip.dart';
import 'package:cat_calories/features/workouts/ui/catalog/catalog_edit_sheets.dart';
import 'package:cat_calories/features/workouts/ui/catalog/equipment_edit_sheet.dart';
import 'package:cat_calories/features/workouts/ui/text_input_dialog.dart';
import 'package:cat_calories/features/workouts/ui/workouts_cubit.dart';
import 'package:cat_calories_core/features/workouts/domain/equipment.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// The place of an entry and the equipment at that place. A long press edits
/// a place or a piece of equipment.
class PlaceEquipmentChips extends StatelessWidget {
  final WorkoutCatalog catalog;
  final String? placeId;
  final String? equipmentId;
  final ValueChanged<String?> onPlace;
  final ValueChanged<String?> onEquipment;

  const PlaceEquipmentChips({
    super.key,
    required this.catalog,
    required this.placeId,
    required this.equipmentId,
    required this.onPlace,
    required this.onEquipment,
  });

  Future<void> _addPlace(BuildContext context) async {
    final cubit = context.read<WorkoutsCubit>();
    final name = await showTextInputDialog(context,
        title: 'New place', label: 'Gym, home, outdoor bar');
    if (name != null && name.isNotEmpty) {
      onPlace((await cubit.createPlace(name)).id);
    }
  }

  Future<void> _addEquipment(BuildContext context, String placeId) async {
    final cubit = context.read<WorkoutsCubit>();
    final name = await showTextInputDialog(context,
        title: 'New equipment', label: 'Machine, bar or band');
    if (name != null && name.isNotEmpty) {
      onEquipment((await cubit.createEquipment(placeId, name)).id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final place = placeId;
    final equipment =
        place == null ? const <Equipment>[] : catalog.equipmentAt(place);
    final label = Theme.of(context)
        .textTheme
        .labelLarge
        ?.copyWith(color: AppColors.of(context).textSecondary);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Place', style: label),
        const SizedBox(height: 6),
        Wrap(spacing: 8, runSpacing: 8, children: [
          SelectableChip(
            label: 'None',
            selected: place == null,
            onTap: () => onPlace(null),
          ),
          for (final item in catalog.pickablePlaces)
            GestureDetector(
              onLongPress: () => PlaceEditSheet.show(context, item),
              child: SelectableChip(
                label: item.name,
                selected: item.id == place,
                onTap: () => onPlace(item.id),
              ),
            ),
          SelectableChip(
            label: 'Place',
            icon: Icons.add,
            selected: false,
            onTap: () => _addPlace(context),
          ),
        ]),
        if (place != null) ...[
          const SizedBox(height: 12),
          Text('Equipment', style: label),
          const SizedBox(height: 6),
          Wrap(spacing: 8, runSpacing: 8, children: [
            SelectableChip(
              label: 'None',
              selected: equipmentId == null,
              onTap: () => onEquipment(null),
            ),
            for (final item in equipment)
              GestureDetector(
                onLongPress: () => EquipmentEditSheet.show(context, item),
                child: SelectableChip(
                  label: item.name,
                  selected: item.id == equipmentId,
                  onTap: () => onEquipment(item.id),
                ),
              ),
            SelectableChip(
              label: 'Equipment',
              icon: Icons.add,
              selected: false,
              onTap: () => _addEquipment(context, place),
            ),
          ]),
        ],
      ],
    );
  }
}
