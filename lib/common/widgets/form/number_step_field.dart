import 'package:cat_calories/common/widgets/form/field_label.dart';
import 'package:cat_calories/common/widgets/form/labeled_field.dart';
import 'package:flutter/material.dart';

/// Accepts a comma as the decimal separator, since phone keypads offer it.
double? parseNumber(String text) =>
    double.tryParse(text.trim().replaceAll(',', '.'));

String numberText(double? value) {
  if (value == null) {
    return '';
  }

  return value.toStringAsFixed(2).replaceFirst(RegExp(r'\.?0+$'), '');
}

/// A number with − and + buttons around a text field, its label above, so the
/// label never covers the digits. An empty field is null.
class NumberStepField extends StatefulWidget {
  final String label;
  final double? value;
  final double step;
  final bool integer;
  final ValueChanged<double?> onChanged;

  const NumberStepField({
    super.key,
    required this.label,
    required this.value,
    required this.step,
    required this.onChanged,
    this.integer = false,
  });

  @override
  State<NumberStepField> createState() => _NumberStepFieldState();
}

class _NumberStepFieldState extends State<NumberStepField> {
  late final TextEditingController _controller =
      TextEditingController(text: numberText(widget.value));

  @override
  void didUpdateWidget(NumberStepField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (parseNumber(_controller.text) != widget.value) {
      _controller.text = numberText(widget.value);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _step(int direction) {
    final current = parseNumber(_controller.text) ?? 0;
    final next = current + direction * widget.step;
    final value = next < 0 ? 0.0 : next;
    _controller.text = numberText(value);
    widget.onChanged(value);
  }

  void _typed(String text) {
    final value = parseNumber(text);
    widget.onChanged(widget.integer ? value?.roundToDouble() : value);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        FieldLabel(widget.label),
        FieldSurface(
          child: Row(
            children: [
              _StepButton(icon: Icons.remove, onTap: () => _step(-1)),
              Expanded(
                child: TextField(
                  controller: _controller,
                  textAlign: TextAlign.center,
                  keyboardType:
                      TextInputType.numberWithOptions(decimal: !widget.integer),
                  onChanged: _typed,
                  style: Theme.of(context).textTheme.titleMedium,
                  decoration: fieldInputDecoration(hint: '—'),
                ),
              ),
              _StepButton(icon: Icons.add, onTap: () => _step(1)),
            ],
          ),
        ),
      ],
    );
  }
}

class _StepButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _StepButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: Icon(icon, size: 20),
      visualDensity: VisualDensity.compact,
      onPressed: onTap,
    );
  }
}
