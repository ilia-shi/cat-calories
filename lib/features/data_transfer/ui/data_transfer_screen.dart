import 'package:cat_calories/app/state/home_bloc.dart';
import 'package:cat_calories/app/state/home_state.dart';
import 'package:cat_calories/common/locator.dart';
import 'package:cat_calories/common/theme/colors.dart';
import 'package:cat_calories/common/widgets/app_card.dart';
import 'package:cat_calories/common/widgets/app_top_bar.dart';
import 'package:cat_calories/common/widgets/error_display.dart';
import 'package:cat_calories/features/data_transfer/ui/data_transfer_cubit.dart';
import 'package:cat_calories/features/data_transfer/ui/import_preview_sheet.dart';
import 'package:cat_calories/features/data_transfer/ui/transfer_files.dart';
import 'package:cat_calories_core/features/data_transfer/domain/transfer_scope.dart';
import 'package:cat_calories_core/features/metrics/domain/day_metric_repository_interface.dart';
import 'package:cat_calories_core/features/workouts/domain/workout_repository_interfaces.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

const _title = 'Import / export';

class DataTransferScreen extends StatelessWidget {
  const DataTransferScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<HomeBloc, AbstractHomeState>(
      buildWhen: (previous, current) => current is HomeFetched,
      builder: (context, state) {
        if (state is! HomeFetched) {
          return const Scaffold(
            appBar: AppTopBar(title: _title),
            body: Center(child: CircularProgressIndicator()),
          );
        }

        return BlocProvider(
          key: ValueKey(state.activeProfile.id),
          create: (_) => DataTransferCubit(
            DataTransferRepositories(
              places: locator.get<WorkoutPlaceRepositoryInterface>(),
              equipment: locator.get<EquipmentRepositoryInterface>(),
              exercises: locator.get<ExerciseRepositoryInterface>(),
              entries: locator.get<ExerciseEntryRepositoryInterface>(),
              dayMetrics: locator.get<DayMetricRepositoryInterface>(),
              bodyMeasurements:
                  locator.get<BodyMeasurementRepositoryInterface>(),
            ),
            const DeviceTransferFiles(),
            state.activeProfile.id!,
          ),
          child: const DataTransferView(),
        );
      },
    );
  }
}

class DataTransferView extends StatelessWidget {
  const DataTransferView({super.key});

  Future<void> _export(BuildContext context, TransferScope scope) async {
    final cubit = context.read<DataTransferCubit>();
    try {
      final path = await cubit.export(scope);
      if (context.mounted) {
        ErrorDisplay.showSuccess(context, 'Saved ${path.split('/').last}');
      }
    } catch (e) {
      if (context.mounted) {
        ErrorDisplay.showError(context, 'Export failed: $e');
      }
    }
  }

  Future<void> _import(BuildContext context, TransferScope scope) async {
    final cubit = context.read<DataTransferCubit>();
    try {
      final preview = await cubit.prepareImport(scope);
      if (preview == null || !context.mounted) {
        return;
      }
      final confirmed = await ImportPreviewSheet.show(context, preview);
      if (confirmed != true) {
        return;
      }
      await cubit.confirm(preview);
      if (context.mounted) {
        ErrorDisplay.showSuccess(
            context, 'Imported ${preview.toWrite} records');
      }
    } catch (e) {
      if (context.mounted) {
        ErrorDisplay.showError(context, 'Import failed: $e');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    const descriptions = {
      TransferScope.workouts:
          'Places, equipment, exercises and entries with their sets',
      TransferScope.metrics: 'Steps, sleep, burned kcal and body measurements',
    };

    return Scaffold(
      appBar: const AppTopBar(title: _title),
      body: BlocBuilder<DataTransferCubit, TransferScope?>(
        builder: (context, busy) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            for (final scope in TransferScope.values) ...[
              _ScopeCard(
                title: scope.title,
                description: descriptions[scope]!,
                busy: busy == scope,
                enabled: busy == null,
                onExport: () => _export(context, scope),
                onImport: () => _import(context, scope),
              ),
              const SizedBox(height: 12),
            ],
          ],
        ),
      ),
    );
  }
}

class _ScopeCard extends StatelessWidget {
  final String title;
  final String description;
  final bool busy;
  final bool enabled;
  final VoidCallback onExport;
  final VoidCallback onImport;

  const _ScopeCard({
    required this.title,
    required this.description,
    required this.busy,
    required this.enabled,
    required this.onExport,
    required this.onImport,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child:
                    Text(title, style: Theme.of(context).textTheme.titleMedium),
              ),
              if (busy)
                const SizedBox.square(
                  dimension: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
            ],
          ),
          const SizedBox(height: 4),
          Text(description,
              style: TextStyle(color: AppColors.of(context).textSecondary)),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: enabled ? onExport : null,
                  icon: const Icon(Icons.ios_share),
                  label: const Text('Export'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton.tonalIcon(
                  onPressed: enabled ? onImport : null,
                  icon: const Icon(Icons.file_open_outlined),
                  label: const Text('Import'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
