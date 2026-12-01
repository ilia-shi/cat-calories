import 'package:cat_calories/common/theme/colors.dart';
import 'package:cat_calories/common/widgets/app_card.dart';
import 'package:cat_calories/common/widgets/form/field_label.dart';
import 'package:flutter/material.dart';

/// A text field with its label always above it, on a squircle surface.
class LabeledField extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final String? hint;
  final TextInputType? keyboardType;
  final ValueChanged<String>? onChanged;
  final int? maxLines;
  final int? minLines;

  const LabeledField({
    super.key,
    required this.label,
    required this.controller,
    this.hint,
    this.keyboardType,
    this.onChanged,
    this.maxLines = 1,
    this.minLines,
  });

  /// A field like an HTML `<textarea>`: starts [lines] tall, Enter starts a
  /// new line, and it grows with its text instead of scrolling.
  const LabeledField.multiline({
    super.key,
    required this.label,
    required this.controller,
    this.hint,
    this.onChanged,
    int lines = 3,
  })  : keyboardType = TextInputType.multiline,
        maxLines = null,
        minLines = lines;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        FieldLabel(label),
        FieldSurface(
          child: TextField(
            controller: controller,
            keyboardType: keyboardType,
            maxLines: maxLines,
            minLines: minLines,
            onChanged: onChanged,
            decoration: fieldInputDecoration(
              hint: hint,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            ),
          ),
        ),
      ],
    );
  }
}

/// The squircle behind a field's input.
class FieldSurface extends StatelessWidget {
  final Widget child;

  const FieldSurface({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: ShapeDecoration(
        color: AppColors.of(context).surfaceSubtle,
        shape: AppCard.squircleBorder(radius: 12),
      ),
      child: child,
    );
  }
}

/// A transparent, borderless input, so the [FieldSurface] behind it shows.
InputDecoration fieldInputDecoration({
  String? hint,
  EdgeInsetsGeometry? padding,
}) =>
    InputDecoration(
      isDense: true,
      filled: true,
      fillColor: Colors.transparent,
      border: InputBorder.none,
      enabledBorder: InputBorder.none,
      focusedBorder: InputBorder.none,
      disabledBorder: InputBorder.none,
      errorBorder: InputBorder.none,
      focusedErrorBorder: InputBorder.none,
      hintText: hint,
      contentPadding: padding,
    );
