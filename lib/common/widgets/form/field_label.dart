import 'package:cat_calories/common/theme/colors.dart';
import 'package:flutter/material.dart';

/// The label above a form field. Every labelled field and chip group uses it,
/// so labels look the same everywhere and never sit inside the input.
class FieldLabel extends StatelessWidget {
  final String text;

  const FieldLabel(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 4),
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: Theme.of(context)
            .textTheme
            .labelMedium
            ?.copyWith(color: AppColors.of(context).textSecondary),
      ),
    );
  }
}
