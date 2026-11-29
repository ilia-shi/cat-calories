import 'package:cat_calories/common/widgets/app_bottom_sheet.dart';
import 'package:cat_calories/common/widgets/app_card.dart';
import 'package:cat_calories/features/workouts/ui/entry/number_step_field.dart';
import 'package:cat_calories/features/workouts/ui/muscles/measurement_row.dart';
import 'package:cat_calories/features/workouts/ui/muscles/muscles_cubit.dart';
import 'package:cat_calories_core/features/calorie_tracking/domain/record_day.dart';
import 'package:cat_calories_core/features/workouts/domain/body_measurement.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

/// Every kind and side with its latest value as a hint. Only filled rows are
/// saved; a row cleared on a day that had a value clears that value.
class BodyMeasurementSheet extends StatefulWidget {
  final List<BodyMeasurementKind> kinds;

  const BodyMeasurementSheet({super.key, required this.kinds});

  static Future<void> show(
    BuildContext context, {
    List<BodyMeasurementKind> kinds = BodyMeasurementKind.values,
  }) {
    final cubit = context.read<MusclesCubit>();

    return AppBottomSheet.show<void>(
      context: context,
      isScrollControlled: true,
      shape: AppCard.squircleBorder(radius: 20, bottom: false),
      builder: (_) => BlocProvider.value(
        value: cubit,
        child: BodyMeasurementSheet(kinds: kinds),
      ),
    );
  }

  @override
  State<BodyMeasurementSheet> createState() => _BodyMeasurementSheetState();
}

class _BodyMeasurementSheetState extends State<BodyMeasurementSheet> {
  DateTime _day = dayOf(DateTime.now());
  final Map<String, MeasurementInput> _inputs = {};
  int _dayVersion = 0;
  String? _error;

  List<(BodyMeasurementKind, MeasurementSide?)> get _rows => [
        for (final kind in widget.kinds)
          for (final side in kind.sides) (kind, side),
      ];

  String _key(BodyMeasurementKind kind, MeasurementSide? side) =>
      '${kind.key}|${side?.key}';

  BodyMeasurement? _onDay(
      MusclesState state, BodyMeasurementKind kind, MeasurementSide? side) {
    final id = bodyMeasurementId(
      profileId: context.read<MusclesCubit>().profileId,
      kindKey: kind.key,
      side: side,
      day: measurementDayKey(_day),
    );
    for (final measurement in state.measurements) {
      if (measurement.id == id && !measurement.isDeleted) {
        return measurement;
      }
    }

    return null;
  }

  Future<void> _pickDay() async {
    final today = dayOf(DateTime.now());
    final picked = await showDatePicker(
      context: context,
      initialDate: _day,
      firstDate: DateTime(2000),
      lastDate: today,
    );
    if (picked != null) {
      setState(() {
        _day = dayOf(picked);
        _inputs.clear();
        _dayVersion++;
      });
    }
  }

  Future<void> _save() async {
    final cubit = context.read<MusclesCubit>();
    final now = DateTime.now();
    final saved = <BodyMeasurement>[];
    final cleared = <BodyMeasurement>[];
    for (final (kind, side) in _rows) {
      final input = _inputs[_key(kind, side)];
      if (input == null) {
        continue;
      }
      final existing = _onDay(cubit.state, kind, side);
      final value = parseNumber(input.value);
      if (value == null) {
        if (input.value.trim().isEmpty && existing != null) {
          cleared.add(existing);
        }
        continue;
      }
      final error = bodyMeasurementError(value, _day, now);
      if (error != null) {
        setState(() => _error = '${kind.title}: $error');
        return;
      }
      saved.add(BodyMeasurement.create(
        profileId: cubit.profileId,
        kind: kind,
        side: side,
        day: _day,
        value: value,
        note: input.note,
        now: now,
      ));
    }

    await cubit.saveMeasurements(saved, cleared);
    if (mounted) {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.read<MusclesCubit>().state;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: SizedBox(
          height: MediaQuery.sizeOf(context).height * 0.8,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                child: Row(
                  children: [
                    Text('Measurements',
                        style: Theme.of(context).textTheme.titleMedium),
                    const Spacer(),
                    TextButton.icon(
                      icon: const Icon(Icons.calendar_today, size: 18),
                      label: Text(DateFormat('EEE d MMM').format(_day)),
                      onPressed: _pickDay,
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  children: [
                    for (final (kind, side) in _rows)
                      MeasurementRow(
                        key: ValueKey('${_key(kind, side)}|$_dayVersion'),
                        kind: kind,
                        side: side,
                        existing: _onDay(state, kind, side),
                        latest: state.measurementOf(kind, side)?.latest,
                        onChanged: (input) => _inputs[_key(kind, side)] = input,
                      ),
                  ],
                ),
              ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Text(_error!,
                      style: TextStyle(
                          color: Theme.of(context).colorScheme.error)),
                ),
              Padding(
                padding: const EdgeInsets.all(20),
                child:
                    FilledButton(onPressed: _save, child: const Text('Save')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
