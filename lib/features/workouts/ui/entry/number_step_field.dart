import 'package:cat_calories/common/theme/colors.dart';
import 'package:cat_calories/common/widgets/app_card.dart';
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
    final colors = AppColors.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 4),
          child: Text(
            widget.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context)
                .textTheme
                .labelMedium
                ?.copyWith(color: colors.textSecondary),
          ),
        ),
        DecoratedBox(
          decoration: ShapeDecoration(
            color: colors.surfaceSubtle,
            shape: AppCard.squircleBorder(radius: 12),
          ),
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
                  decoration: InputDecoration(
                    isDense: true,
                    filled: true,
                    fillColor: Colors.transparent,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    disabledBorder: InputBorder.none,
                    errorBorder: InputBorder.none,
                    focusedErrorBorder: InputBorder.none,
                    hintText: '—',
                  ),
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
