import 'package:cat_calories/common/widgets/form/field_label.dart';
import 'package:cat_calories/common/widgets/selectable_chip.dart';
import 'package:cat_calories_core/features/workouts/domain/exercise_set.dart';
import 'package:flutter/material.dart';

const _rirTop = 5;

/// Left, right, both; tapping the chosen side clears it.
class SideChips extends StatelessWidget {
  final SetSide? side;
  final ValueChanged<SetSide?> onChanged;

  const SideChips({super.key, required this.side, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final option in SetSide.values)
          SelectableChip(
            label: option.label,
            selected: side == option,
            onTap: () => onChanged(side == option ? null : option),
          ),
      ],
    );
  }
}

/// Felt reps in reserve. One tap picks a value; a tap on a second value while
/// one is picked makes a range; `?` clears; `5+` has no upper bound. An old `4+`
/// matches no chip.
class RirChips extends StatelessWidget {
  final int? min;
  final int? max;
  final void Function(int? min, int? max) onChanged;

  const RirChips({
    super.key,
    required this.min,
    required this.max,
    required this.onChanged,
  });

  bool _isSelected(int value) {
    final low = min;
    if (low == null) {
      return false;
    }
    if (max == null) {
      return value == _rirTop && low == _rirTop;
    }

    return value >= low && value <= max!;
  }

  void _tap(int value) {
    if (value == _rirTop) {
      onChanged(_rirTop, null);
      return;
    }

    final low = min;
    final single = low != null && low == max;
    if (single && low != value) {
      onChanged(value < low ? value : low, value < low ? low : value);
      return;
    }

    onChanged(value, value);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        const FieldLabel('RIR'),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (var value = 0; value <= _rirTop; value++)
              SelectableChip(
                label: value == _rirTop ? '$_rirTop+' : '$value',
                selected: _isSelected(value),
                onTap: () => _tap(value),
              ),
            SelectableChip(
              label: '?',
              selected: min == null && max == null,
              onTap: () => onChanged(null, null),
            ),
          ],
        ),
      ],
    );
  }
}

/// kg, lb or an unknown unit.
class WeightUnitChips extends StatelessWidget {
  final WeightUnit? unit;
  final ValueChanged<WeightUnit?> onUnit;

  const WeightUnitChips({super.key, required this.unit, required this.onUnit});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final option in WeightUnit.values)
          SelectableChip(
            label: option.key,
            selected: unit == option,
            onTap: () => onUnit(option),
          ),
        SelectableChip(
          label: '?',
          selected: unit == null,
          onTap: () => onUnit(null),
        ),
      ],
    );
  }
}

/// How many implements carry the weight: 2 gives `20+20 kg`.
class ImplementsChips extends StatelessWidget {
  final int count;
  final ValueChanged<int> onChanged;

  const ImplementsChips({
    super.key,
    required this.count,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        const FieldLabel('Implements'),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final option in const [1, 2])
              SelectableChip(
                label: '$option',
                selected: count == option,
                onTap: () => onChanged(option),
              ),
          ],
        ),
      ],
    );
  }
}
