import 'package:cat_calories/common/widgets/selectable_chip.dart';
import 'package:cat_calories/features/workouts/ui/catalog/catalog_edit_sheets.dart';
import 'package:cat_calories/features/workouts/ui/catalog/catalog_sheet_frame.dart';
import 'package:cat_calories/features/workouts/ui/workouts_cubit.dart';
import 'package:cat_calories_core/features/workouts/domain/equipment.dart';
import 'package:cat_calories_core/features/workouts/domain/exercise_set.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class EquipmentEditSheet extends StatefulWidget {
  final Equipment equipment;

  const EquipmentEditSheet({super.key, required this.equipment});

  static Future<void> show(BuildContext context, Equipment equipment) =>
      showWithWorkoutsCubit(context, EquipmentEditSheet(equipment: equipment));

  @override
  State<EquipmentEditSheet> createState() => _EquipmentEditSheetState();
}

class _EquipmentEditSheetState extends State<EquipmentEditSheet> {
  late final _name = TextEditingController(text: widget.equipment.name);
  late final _setup =
      TextEditingController(text: widget.equipment.setupNote ?? '');
  late final _load =
      TextEditingController(text: widget.equipment.loadNote ?? '');
  late WeightUnit? _unit = widget.equipment.weightUnit;
  late bool _archived = widget.equipment.isArchived;

  @override
  void dispose() {
    _name.dispose();
    _setup.dispose();
    _load.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_name.text.trim().isEmpty) {
      return;
    }
    await context.read<WorkoutsCubit>().saveEquipment(widget.equipment.edited(
          name: _name.text,
          weightUnit: _unit,
          setupNote: _setup.text,
          loadNote: _load.text,
          archived: _archived,
          now: DateTime.now(),
        ));
    if (mounted) {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return CatalogSheetFrame(
      title: 'Equipment',
      archived: _archived,
      archiveHint: 'Hidden when picking equipment',
      onArchived: (value) => setState(() => _archived = value),
      onSave: _save,
      fields: [
        CatalogTextField(controller: _name, label: 'Name'),
        const SizedBox(height: 12),
        Wrap(spacing: 8, children: [
          for (final unit in [...WeightUnit.values, null])
            SelectableChip(
              label: unit?.key ?? 'unit unknown',
              selected: _unit == unit,
              onTap: () => setState(() => _unit = unit),
            ),
        ]),
        CatalogTextField(
            controller: _setup, label: 'Setup', hint: 'pos 4/6, seat 3'),
        CatalogTextField(
          controller: _load,
          label: 'What the number means',
          hint: 'Plates per side, bar not counted',
          maxLines: 3,
        ),
      ],
    );
  }
}
