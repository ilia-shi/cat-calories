import 'package:cat_calories/common/theme/colors.dart';
import 'package:cat_calories_core/features/workouts/domain/muscle_load.dart';
import 'package:flutter/material.dart';

/// Above 20 sets a week is a warning, not more of the same colour.
const Color _warning = Colors.deepOrange;

/// The fill for a band, or null for no sets.
Color? loadBandColor(BuildContext context, LoadBand band) {
  final colors = AppColors.of(context);
  final primary = Theme.of(context).colorScheme.primary;

  return switch (band) {
    LoadBand.none => null,
    LoadBand.low => colors.tintedSurface(primary, alpha: 0.25),
    LoadBand.light => colors.tintedSurface(primary, alpha: 0.55),
    LoadBand.target => primary,
    LoadBand.high => _warning,
  };
}

/// The colour bands with their ranges, labelled as a guide.
class LoadLegend extends StatelessWidget {
  const LoadLegend({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    const bands = {
      LoadBand.low: '<6',
      LoadBand.light: '6–9',
      LoadBand.target: '10–20',
      LoadBand.high: '>20',
    };
    final style = Theme.of(context)
        .textTheme
        .labelSmall
        ?.copyWith(color: colors.textSecondary);

    return Wrap(
      spacing: 12,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text('Sets in 7 days, a guide:', style: style),
        for (final entry in bands.entries)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: loadBandColor(context, entry.key),
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 4),
              Text(entry.value, style: style),
            ],
          ),
      ],
    );
  }
}
