import 'package:cat_calories/common/widgets/form/field_grid.dart';
import 'package:cat_calories/common/widgets/form/labeled_field.dart';
import 'package:cat_calories/common/widgets/form/number_step_field.dart';
import 'package:cat_calories_core/features/workouts/domain/exercise_set.dart';
import 'package:flutter/material.dart';

/// `1:13` or `73` seconds; null when empty or unreadable.
int? parseDuration(String text) {
  final trimmed = text.trim();
  if (trimmed.isEmpty) {
    return null;
  }
  final pieces = trimmed.split(':').map(int.tryParse).toList();
  if (pieces.any((piece) => piece == null)) {
    return null;
  }

  return pieces.fold<int>(0, (total, piece) => total * 60 + piece!);
}

String durationText(int? seconds) {
  if (seconds == null) {
    return '';
  }

  return '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
}

/// `10/5/4/5`; null when empty or unreadable.
List<int>? parseParts(String text) {
  final pieces = text
      .split('/')
      .map((piece) => int.tryParse(piece.trim()))
      .where((piece) => piece != null)
      .cast<int>()
      .toList();

  return pieces.isEmpty ? null : pieces;
}

/// Values most sets do not have: cardio numbers, load note, alternation,
/// rest-pause parts, warm-up and a note. Fields are created once; the editor is
/// rebuilt with a new key when its set is replaced.
class SetMoreFields extends StatefulWidget {
  final ExerciseSet set;
  final ValueChanged<ExerciseSet> onChanged;

  const SetMoreFields({super.key, required this.set, required this.onChanged});

  @override
  State<SetMoreFields> createState() => _SetMoreFieldsState();
}

class _SetMoreFieldsState extends State<SetMoreFields> {
  late final ExerciseSet _initial = widget.set;
  late final _duration =
      TextEditingController(text: durationText(_initial.durationSeconds));
  late final _distance = TextEditingController(
      text: numberText(_initial.distanceMeters == null
          ? null
          : _initial.distanceMeters! / 1000));
  late final _level = TextEditingController(text: _initial.level ?? '');
  late final _heartRate =
      TextEditingController(text: _initial.heartRate?.toString() ?? '');
  late final _kcal = TextEditingController(text: numberText(_initial.kcal));
  late final _loadNote = TextEditingController(text: _initial.loadNote ?? '');
  late final _chunk =
      TextEditingController(text: _initial.chunk?.toString() ?? '');
  late final _parts =
      TextEditingController(text: _initial.parts?.join('/') ?? '');
  late final _note = TextEditingController(text: _initial.note ?? '');

  List<TextEditingController> get _all => [
        _duration,
        _distance,
        _level,
        _heartRate,
        _kcal,
        _loadNote,
        _chunk,
        _parts,
        _note,
      ];

  @override
  void dispose() {
    for (final controller in _all) {
      controller.dispose();
    }
    super.dispose();
  }

  String? _text(TextEditingController controller) {
    final trimmed = controller.text.trim();

    return trimmed.isEmpty ? null : trimmed;
  }

  void _changed() {
    final distanceKm = parseNumber(_distance.text);
    final parts = parseParts(_parts.text);
    widget.onChanged(widget.set.copyWith(
      durationSeconds: parseDuration(_duration.text),
      distanceMeters: distanceKm == null ? null : distanceKm * 1000,
      level: _text(_level),
      heartRate: int.tryParse(_heartRate.text.trim()),
      kcal: parseNumber(_kcal.text),
      loadNote: _text(_loadNote),
      chunk: int.tryParse(_chunk.text.trim()),
      parts: parts,
      reps: parts == null
          ? widget.set.reps
          : parts.fold<int>(0, (total, part) => total + part),
      note: _text(_note),
    ));
  }

  Widget _field(
    TextEditingController controller,
    String label, {
    String? hint,
    TextInputType? keyboard,
  }) {
    return LabeledField(
      label: label,
      controller: controller,
      hint: hint,
      keyboardType: keyboard,
      onChanged: (_) => _changed(),
    );
  }

  @override
  Widget build(BuildContext context) {
    const number = TextInputType.numberWithOptions(decimal: true);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        FieldGrid(rows: [
          [
            _field(_duration, 'Time', hint: '1:13'),
            _field(_distance, 'km', keyboard: number),
            _field(_kcal, 'kcal', keyboard: number),
          ],
          [
            _field(_level, 'Level', hint: '21/25'),
            _field(_heartRate, 'bpm', keyboard: TextInputType.number),
            _field(_chunk, 'Alternate by', keyboard: TextInputType.number),
          ],
          [_field(_loadNote, 'Load', hint: 'black band, backpack 5 kg')],
          [_field(_parts, 'Rest-pause parts', hint: '10/5/4/5')],
          [
            LabeledField.multiline(
              label: 'Note',
              controller: _note,
              onChanged: (_) => _changed(),
            ),
          ],
        ]),
        const SizedBox(height: FieldGrid.gap / 2),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Warm-up or calibration'),
          value: widget.set.kind == SetKind.warmup,
          onChanged: (warmup) => widget.onChanged(widget.set
              .copyWith(kind: warmup ? SetKind.warmup : SetKind.working)),
        ),
      ],
    );
  }
}
