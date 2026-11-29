import 'package:cat_calories/common/theme/colors.dart';
import 'package:cat_calories/features/workouts/ui/entry/number_step_field.dart';
import 'package:cat_calories_core/features/workouts/domain/body_measurement.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// What the user typed in one row.
final class MeasurementInput {
  final String value;
  final String? note;

  const MeasurementInput(this.value, this.note);
}

/// One kind and side: a value field with the latest value as a hint, a
/// note behind a button, and the day's own value pre-filled.
class MeasurementRow extends StatefulWidget {
  final BodyMeasurementKind kind;
  final MeasurementSide? side;
  final BodyMeasurement? existing;
  final BodyMeasurement? latest;
  final ValueChanged<MeasurementInput> onChanged;

  const MeasurementRow({
    super.key,
    required this.kind,
    required this.side,
    required this.existing,
    required this.latest,
    required this.onChanged,
  });

  @override
  State<MeasurementRow> createState() => _MeasurementRowState();
}

class _MeasurementRowState extends State<MeasurementRow> {
  late final _value =
      TextEditingController(text: numberText(widget.existing?.value));
  late final _note = TextEditingController(text: widget.existing?.note ?? '');
  late bool _showNote = widget.existing?.note != null;

  @override
  void dispose() {
    _value.dispose();
    _note.dispose();
    super.dispose();
  }

  void _changed() {
    final note = _note.text.trim();
    widget.onChanged(MeasurementInput(_value.text, note.isEmpty ? null : note));
  }

  @override
  Widget build(BuildContext context) {
    final latest = widget.latest;
    final hint = latest == null
        ? null
        : '${numberText(latest.value)} on '
            '${DateFormat('d MMM').format(latest.date)}';
    final label = [
      widget.kind.title,
      if (widget.side != null) widget.side!.label,
    ].join(' ');

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _value,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                onChanged: (_) => _changed(),
                decoration: InputDecoration(
                  labelText: label,
                  hintText: hint,
                  suffixText: widget.kind.unit,
                ),
              ),
            ),
            IconButton(
              tooltip: 'Note',
              icon: Icon(Icons.notes,
                  color: _showNote ? null : AppColors.of(context).textTertiary),
              onPressed: () => setState(() => _showNote = !_showNote),
            ),
            if (widget.existing != null)
              IconButton(
                tooltip: 'Clear',
                icon: const Icon(Icons.close),
                onPressed: () {
                  _value.clear();
                  _changed();
                },
              ),
          ],
        ),
        if (_showNote)
          TextField(
            controller: _note,
            onChanged: (_) => _changed(),
            decoration: const InputDecoration(
              labelText: 'Note',
              hintText: 'approximately',
            ),
          ),
      ],
    );
  }
}
