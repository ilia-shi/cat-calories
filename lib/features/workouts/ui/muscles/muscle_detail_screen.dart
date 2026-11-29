import 'package:cat_calories/common/theme/colors.dart';
import 'package:cat_calories/common/widgets/app_card.dart';
import 'package:cat_calories/common/widgets/app_top_bar.dart';
import 'package:cat_calories/features/workouts/ui/muscles/body_measurement_sheet.dart';
import 'package:cat_calories/features/workouts/ui/muscles/muscles_cubit.dart';
import 'package:cat_calories/features/workouts/ui/muscles/weekly_charts.dart';
import 'package:cat_calories_core/features/workouts/domain/body_measurement.dart';
import 'package:cat_calories_core/features/workouts/domain/muscle_group.dart';
import 'package:cat_calories_core/features/workouts/domain/muscle_load.dart';
import 'package:cat_calories_core/features/workouts/domain/set_format.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

/// The latest value of [kind] and [side] at the end of each trend window.
List<double?> measurementSeries(
  MusclesState state,
  BodyMeasurementKind kind,
  MeasurementSide? side,
) =>
    [
      for (final end in trendWindowEnds(state.windowEnd))
        measurementTrend(
          measurements: state.measurements,
          kind: kind,
          side: side,
          since: end,
          until: end,
        )?.latest.value,
    ];

/// Weekly sets of one muscle per side and the circumference over it on one
/// time axis, with body weight and waist as context, and this window's
/// exercises that counted for it.
class MuscleDetailScreen extends StatelessWidget {
  final MuscleGroup muscle;

  const MuscleDetailScreen({super.key, required this.muscle});

  List<ChartSeries> _lines(
    BuildContext context,
    MusclesState state,
    BodyMeasurementKind kind,
  ) {
    final primary = Theme.of(context).colorScheme.primary;
    final faded = AppColors.of(context).tintedSurface(primary, alpha: 0.45);

    return [
      for (final side in kind.sides)
        ChartSeries(
          side?.label ?? kind.title,
          measurementSeries(state, kind, side),
          side == MeasurementSide.right ? faded : primary,
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final linked = BodyMeasurementKind.linkedTo(muscle);
    final format = DateFormat('d MMM');

    return Scaffold(
      appBar: AppTopBar(title: muscle.title),
      body: BlocBuilder<MusclesCubit, MusclesState>(
        builder: (context, state) {
          final ends = trendWindowEnds(state.windowEnd);
          final contextKinds = [
            BodyMeasurementKind.bodyWeight,
            if (linked != BodyMeasurementKind.waist) BodyMeasurementKind.waist,
          ];

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _Section(
                title: 'Sets per week, L and R',
                child: WeeklyBarsChart(
                  left: [for (final week in state.trend) week.of(muscle).left],
                  right: [
                    for (final week in state.trend) week.of(muscle).right,
                  ],
                ),
              ),
              if (linked != null)
                _Section(
                  title: linked.title,
                  action: TextButton(
                    onPressed: () =>
                        BodyMeasurementSheet.show(context, kinds: [linked]),
                    child: const Text('Measure'),
                  ),
                  child:
                      WeeklyLineChart(series: _lines(context, state, linked)),
                ),
              for (final kind in contextKinds)
                _Section(
                  title: kind.title,
                  child: WeeklyLineChart(series: _lines(context, state, kind)),
                ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(format.format(ends.first)),
                  Text(format.format(ends.last)),
                ],
              ),
              const SizedBox(height: 16),
              _WindowExercises(state: state, muscle: muscle),
            ],
          );
        },
      ),
    );
  }
}

class _Section extends StatelessWidget {
  final String title;
  final Widget child;
  final Widget? action;

  const _Section({required this.title, required this.child, this.action});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child:
                    Text(title, style: Theme.of(context).textTheme.labelLarge),
              ),
              if (action != null) action!,
            ],
          ),
          const SizedBox(height: 4),
          child,
        ],
      ),
    );
  }
}

class _WindowExercises extends StatelessWidget {
  final MusclesState state;
  final MuscleGroup muscle;

  const _WindowExercises({required this.state, required this.muscle});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final entries = state.entriesFor(muscle);
    if (entries.isEmpty) {
      return Text('No sets for this muscle in the selected 7 days',
          style: TextStyle(color: colors.textSecondary));
    }

    return AppCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final entry in entries)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${state.exercises[entry.exerciseId]?.name ?? 'Exercise'}'
                    ' · ${DateFormat('EEE d MMM').format(entry.start)}'
                    '${state.exercises[entry.exerciseId]?.roleOf(muscle) == MuscleRole.secondary ? ' · secondary' : ''}',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  Text(entry.sets.map(formatSet).join(' / '),
                      style: TextStyle(color: colors.textSecondary)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
