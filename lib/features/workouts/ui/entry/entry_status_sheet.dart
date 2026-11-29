import 'package:cat_calories/common/widgets/app_bottom_sheet.dart';
import 'package:cat_calories/common/widgets/app_card.dart';
import 'package:cat_calories/common/widgets/selectable_chip.dart';
import 'package:cat_calories_core/features/workouts/domain/exercise_entry.dart';
import 'package:flutter/material.dart';

const _reasons = ['busy', 'broken', 'no time'];

/// Done, skipped with a reason, or done but not counted.
class EntryStatusSheet extends StatefulWidget {
  final EntryStatus status;
  final String? skipReason;

  const EntryStatusSheet({super.key, required this.status, this.skipReason});

  /// Resolves to the chosen status and reason, or null when dismissed.
  static Future<(EntryStatus, String?)?> show(
    BuildContext context, {
    required EntryStatus status,
    String? skipReason,
  }) {
    return AppBottomSheet.show<(EntryStatus, String?)>(
      context: context,
      isScrollControlled: true,
      shape: AppCard.squircleBorder(radius: 20, bottom: false),
      builder: (_) => EntryStatusSheet(status: status, skipReason: skipReason),
    );
  }

  @override
  State<EntryStatusSheet> createState() => _EntryStatusSheetState();
}

class _EntryStatusSheetState extends State<EntryStatusSheet> {
  late EntryStatus _status = widget.status;
  late final TextEditingController _reason =
      TextEditingController(text: widget.skipReason ?? '');

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  void _submit() {
    final reason = _reason.text.trim();
    Navigator.pop(context, (_status, reason.isEmpty ? null : reason));
  }

  @override
  Widget build(BuildContext context) {
    const labels = {
      EntryStatus.done: 'Done',
      EntryStatus.skipped: 'Skipped',
      EntryStatus.notCounted: 'Not counted',
    };

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(spacing: 8, children: [
                for (final status in EntryStatus.values)
                  SelectableChip(
                    label: labels[status]!,
                    selected: _status == status,
                    onTap: () => setState(() => _status = status),
                  ),
              ]),
              if (_status == EntryStatus.skipped) ...[
                const SizedBox(height: 12),
                Wrap(spacing: 8, children: [
                  for (final reason in _reasons)
                    SelectableChip(
                      label: reason,
                      selected: _reason.text == reason,
                      onTap: () => setState(() => _reason.text = reason),
                    ),
                ]),
                TextField(
                  controller: _reason,
                  decoration: const InputDecoration(labelText: 'Reason'),
                  onChanged: (_) => setState(() {}),
                ),
              ],
              const SizedBox(height: 16),
              FilledButton(onPressed: _submit, child: const Text('Save')),
            ],
          ),
        ),
      ),
    );
  }
}
