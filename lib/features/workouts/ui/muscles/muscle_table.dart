import 'package:cat_calories/common/theme/colors.dart';
import 'package:cat_calories/features/workouts/ui/muscles/muscles_cubit.dart';
import 'package:cat_calories_core/features/workouts/domain/body_measurement.dart';
import 'package:cat_calories_core/features/workouts/domain/muscle_group.dart';
import 'package:cat_calories_core/features/workouts/domain/set_format.dart';
import 'package:flutter/material.dart';

/// `L 31.8 cm (+0.8)`, both sides on a per-side kind, `—` when never measured.
String measurementSummary(MusclesState state, BodyMeasurementKind kind) {
  final parts = <String>[];
  for (final side in kind.sides) {
    final trend = state.measurementOf(kind, side);
    if (trend == null) {
      continue;
    }
    final change = trend.change;
    final text = [
      if (side != null) side.label,
      formatMeasurement(kind, trend.latest.value),
      if (change != null) '(${formatMeasurementChange(change)})',
    ].join(' ');
    parts.add(text);
  }

  return parts.isEmpty ? '—' : parts.join('\n');
}

/// Muscles by body region with their sets in the window, the left/right split
/// when uneven, an 8-week trend and the linked circumference.
class MuscleTable extends StatelessWidget {
  final MusclesState state;
  final ValueChanged<MuscleGroup> onTap;

  const MuscleTable({super.key, required this.state, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final heading = Theme.of(context)
        .textTheme
        .labelLarge
        ?.copyWith(color: colors.textSecondary);
    final untagged = state.load.untaggedSets;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final region in BodyRegion.values) ...[
          Padding(
            padding: const EdgeInsets.only(top: 12, bottom: 4),
            child: Text(region.title, style: heading),
          ),
          for (final muscle
              in MuscleGroup.values.where((m) => m.region == region))
            _MuscleRow(
                muscle: muscle, state: state, onTap: () => onTap(muscle)),
        ],
        if (untagged > 0)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text('no muscle group: $untagged sets',
                style: TextStyle(color: colors.textSecondary)),
          ),
      ],
    );
  }
}

class _MuscleRow extends StatelessWidget {
  final MuscleGroup muscle;
  final MusclesState state;
  final VoidCallback onTap;

  const _MuscleRow({
    required this.muscle,
    required this.state,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final load = state.load.of(muscle);
    final kind = BodyMeasurementKind.linkedTo(muscle);
    final secondary = TextStyle(color: colors.textSecondary, fontSize: 12);

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            Expanded(
              flex: 4,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(muscle.title),
                  if (load.isUneven)
                    Text(
                        'L ${formatNumber(load.left)} / '
                        'R ${formatNumber(load.right)}',
                        style: secondary),
                ],
              ),
            ),
            SizedBox(
              width: 36,
              child: Text(formatNumber(load.total),
                  textAlign: TextAlign.end,
                  style: Theme.of(context).textTheme.titleSmall),
            ),
            const SizedBox(width: 12),
            SizedBox(
              width: 48,
              height: 20,
              child: _Sparkline(
                values: [for (final week in state.trend) week.of(muscle).total],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 4,
              child: Text(
                kind == null ? '' : measurementSummary(state, kind),
                textAlign: TextAlign.end,
                style: secondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Weekly totals as small bars, oldest first.
class _Sparkline extends StatelessWidget {
  final List<double> values;

  const _Sparkline({required this.values});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _SparklinePainter(
        values,
        Theme.of(context).colorScheme.primary,
        AppColors.of(context).border,
      ),
    );
  }
}

class _SparklinePainter extends CustomPainter {
  final List<double> values;
  final Color bar;
  final Color empty;

  _SparklinePainter(this.values, this.bar, this.empty);

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) {
      return;
    }
    final top = values.fold<double>(1, (a, b) => b > a ? b : a);
    final slot = size.width / values.length;
    for (var i = 0; i < values.length; i++) {
      final height = values[i] <= 0 ? 1.5 : size.height * values[i] / top;
      canvas.drawRect(
        Rect.fromLTWH(i * slot + 1, size.height - height, slot - 2, height),
        Paint()..color = values[i] <= 0 ? empty : bar,
      );
    }
  }

  @override
  bool shouldRepaint(_SparklinePainter old) =>
      old.values != values || old.bar != bar || old.empty != empty;
}
