import 'package:cat_calories/app/state/home_bloc.dart';
import 'package:cat_calories/app/state/home_state.dart';
import 'package:cat_calories/common/locator.dart';
import 'package:cat_calories/common/widgets/app_bottom_sheet.dart';
import 'package:cat_calories/common/widgets/app_top_bar.dart';
import 'package:cat_calories/features/workouts/ui/muscles/body_map.dart';
import 'package:cat_calories/features/workouts/ui/muscles/body_map_data.dart';
import 'package:cat_calories/features/workouts/ui/muscles/body_measurement_sheet.dart';
import 'package:cat_calories/features/workouts/ui/muscles/load_colors.dart';
import 'package:cat_calories/features/workouts/ui/muscles/muscle_detail_screen.dart';
import 'package:cat_calories/features/workouts/ui/muscles/muscle_table.dart';
import 'package:cat_calories/features/workouts/ui/muscles/muscles_cubit.dart';
import 'package:cat_calories_core/features/workouts/domain/body_measurement.dart';
import 'package:cat_calories_core/features/workouts/domain/muscle_group.dart';
import 'package:cat_calories_core/features/workouts/domain/muscle_load.dart';
import 'package:cat_calories_core/features/workouts/domain/workout_repository_interfaces.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

class MusclesScreen extends StatelessWidget {
  const MusclesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<HomeBloc, AbstractHomeState>(
      buildWhen: (previous, current) => current is HomeFetched,
      builder: (context, state) {
        if (state is! HomeFetched) {
          return const Scaffold(
            appBar: AppTopBar(title: 'Muscles'),
            body: Center(child: CircularProgressIndicator()),
          );
        }

        return BlocProvider(
          key: ValueKey(state.activeProfile.id),
          create: (_) => MusclesCubit(
            locator.get<ExerciseEntryRepositoryInterface>(),
            locator.get<ExerciseRepositoryInterface>(),
            locator.get<BodyMeasurementRepositoryInterface>(),
            state.activeProfile.id!,
          )..load(),
          child: MusclesView(views: loadBodyViews()),
        );
      },
    );
  }
}

/// Colours a region half by the most loaded of its muscles on that side.
Color? Function(List<MuscleGroup>, MeasurementSide) loadColorFor(
  BuildContext context,
  MuscleLoad load,
) {
  return (muscles, side) {
    var top = 0.0;
    for (final muscle in muscles) {
      final sides = load.of(muscle);
      final value = side == MeasurementSide.left ? sides.left : sides.right;
      if (value > top) {
        top = value;
      }
    }

    return loadBandColor(context, LoadBand.of(top));
  };
}

class MusclesView extends StatelessWidget {
  final Future<Map<BodyView, BodyViewShape>> views;

  const MusclesView({super.key, required this.views});

  Future<void> _openRegion(BuildContext context, List<MuscleGroup> muscles) {
    if (muscles.length == 1) {
      return _openMuscle(context, muscles.single);
    }

    return AppBottomSheet.show<void>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final muscle in muscles)
              ListTile(
                title: Text(muscle.title),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _openMuscle(context, muscle);
                },
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _openMuscle(BuildContext context, MuscleGroup muscle) {
    final cubit = context.read<MusclesCubit>();

    return Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => BlocProvider.value(
        value: cubit,
        child: MuscleDetailScreen(muscle: muscle),
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<MusclesCubit>();
    final format = DateFormat('d MMM');

    return Scaffold(
      appBar: AppTopBar(
        title: 'Muscles',
        actions: [
          AppTopBarAction(
            icon: Icons.straighten,
            tooltip: 'Measure',
            onPressed: () => BodyMeasurementSheet.show(context),
          ),
        ],
      ),
      body: BlocBuilder<MusclesCubit, MusclesState>(
        builder: (context, state) {
          if (state.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            children: [
              Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.chevron_left),
                    onPressed: () => cubit.shift(-1),
                  ),
                  Expanded(
                    child: Text(
                      '${format.format(state.windowStart)} – '
                      '${format.format(state.windowEnd)}',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.chevron_right),
                    onPressed: cubit.canGoForward ? () => cubit.shift(1) : null,
                  ),
                ],
              ),
              FutureBuilder<Map<BodyView, BodyViewShape>>(
                future: views,
                builder: (context, snapshot) {
                  final data = snapshot.data;
                  if (data == null) {
                    return const SizedBox(height: 16);
                  }

                  return BodyMap(
                    views: data,
                    colorFor: loadColorFor(context, state.load),
                    onRegionTap: (muscles) => _openRegion(context, muscles),
                  );
                },
              ),
              const SizedBox(height: 8),
              const LoadLegend(),
              MuscleTable(
                state: state,
                onTap: (muscle) => _openMuscle(context, muscle),
              ),
            ],
          );
        },
      ),
    );
  }
}
