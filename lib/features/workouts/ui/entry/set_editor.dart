import 'package:cat_calories/common/widgets/form/field_grid.dart';
import 'package:cat_calories/common/widgets/form/number_step_field.dart';
import 'package:cat_calories/features/workouts/ui/entry/set_chip_rows.dart';
import 'package:cat_calories/features/workouts/ui/entry/set_more_fields.dart';
import 'package:cat_calories_core/features/workouts/domain/exercise_set.dart';
import 'package:flutter/material.dart';

/// Edits one set. Every field may stay empty. Give it a new key when [initial]
/// is replaced from outside, so its fields start over.
class SetEditor extends StatefulWidget {
  final ExerciseSet initial;
  final ValueChanged<ExerciseSet> onChanged;

  const SetEditor({super.key, required this.initial, required this.onChanged});

  @override
  State<SetEditor> createState() => _SetEditorState();
}

class _SetEditorState extends State<SetEditor> {
  late ExerciseSet _set = widget.initial;
  late bool _showMore = _hasMoreValues(widget.initial);

  static bool _hasMoreValues(ExerciseSet set) =>
      set.durationSeconds != null ||
      set.distanceMeters != null ||
      set.level != null ||
      set.heartRate != null ||
      set.kcal != null ||
      set.loadNote != null ||
      set.chunk != null ||
      set.parts != null ||
      set.note != null ||
      set.kind == SetKind.warmup;

  void _update(ExerciseSet set) {
    setState(() => _set = set);
    widget.onChanged(set);
  }

  @override
  Widget build(BuildContext context) {
    final step = _set.weightUnit == WeightUnit.lb ? 5.0 : 2.5;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SideChips(
          side: _set.side,
          onChanged: (side) => _update(_set.copyWith(side: side)),
        ),
        const SizedBox(height: FieldGrid.gap),
        FieldGrid(rows: [
          [
            NumberStepField(
              label: 'Reps',
              value: _set.reps?.toDouble(),
              step: 1,
              integer: true,
              onChanged: (value) =>
                  _update(_set.copyWith(reps: value?.round())),
            ),
            NumberStepField(
              label: _set.weightUnit == null
                  ? 'Weight'
                  : 'Weight, ${_set.weightUnit!.key}',
              value: _set.weight,
              step: step,
              onChanged: (value) => _update(_set.copyWith(weight: value)),
            ),
          ],
          [
            WeightUnitChips(
              unit: _set.weightUnit,
              onUnit: (unit) => _update(_set.copyWith(weightUnit: unit)),
            ),
          ],
          [
            ImplementsChips(
              count: _set.implementCount,
              onChanged: (count) =>
                  _update(_set.copyWith(implements: count == 1 ? null : count)),
            ),
          ],
          [
            RirChips(
              min: _set.rirMin,
              max: _set.rirMax,
              onChanged: (min, max) =>
                  _update(_set.copyWith(rirMin: min, rirMax: max)),
            ),
          ],
        ]),
        const SizedBox(height: FieldGrid.gap),
        if (_showMore)
          SetMoreFields(set: _set, onChanged: _update)
        else
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              icon: const Icon(Icons.expand_more),
              label: const Text('Time, cardio, load, note'),
              onPressed: () => setState(() => _showMore = true),
            ),
          ),
      ],
    );
  }
}
