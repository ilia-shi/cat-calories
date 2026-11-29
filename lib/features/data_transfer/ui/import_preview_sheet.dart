import 'package:cat_calories/common/theme/colors.dart';
import 'package:cat_calories/common/widgets/app_bottom_sheet.dart';
import 'package:cat_calories/common/widgets/app_card.dart';
import 'package:cat_calories/features/data_transfer/ui/data_transfer_cubit.dart';
import 'package:cat_calories_core/features/data_transfer/domain/import_plan.dart';
import 'package:flutter/material.dart';

/// The counts an import would write, with Import to confirm, or the problems
/// that keep a file from being imported.
class ImportPreviewSheet extends StatelessWidget {
  final ImportPreview preview;

  const ImportPreviewSheet({super.key, required this.preview});

  /// Resolves to true when the user confirmed the import.
  static Future<bool?> show(BuildContext context, ImportPreview preview) {
    return AppBottomSheet.show<bool>(
      context: context,
      isScrollControlled: true,
      shape: AppCard.squircleBorder(radius: 20, bottom: false),
      builder: (_) => ImportPreviewSheet(preview: preview),
    );
  }

  @override
  Widget build(BuildContext context) {
    final rejected = preview.errors.isNotEmpty;
    final title = rejected
        ? 'Not imported: ${preview.errors.length} '
            '${preview.errors.length == 1 ? 'problem' : 'problems'}'
        : 'Import ${preview.scope.title.toLowerCase()}';

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.8,
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(title, style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 12),
              Flexible(
                child: rejected
                    ? _ErrorList(messages: [
                        for (final error in preview.errors) error.toString(),
                      ])
                    : _Counts(groups: preview.groups),
              ),
              const SizedBox(height: 16),
              _Actions(
                canImport: !preview.writesNothing,
                nothingToImport: !rejected && preview.writesNothing,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Counts extends StatelessWidget {
  final List<PlanGroup<Object>> groups;

  const _Counts({required this.groups});

  @override
  Widget build(BuildContext context) {
    final secondary = TextStyle(color: AppColors.of(context).textSecondary);

    return ListView(
      shrinkWrap: true,
      children: [
        for (final group in groups)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(group.title),
                Text(
                  '${group.added.length} new · '
                  '${group.updated.length} updated · '
                  '${group.unchanged} unchanged',
                  style: secondary,
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _ErrorList extends StatelessWidget {
  final List<String> messages;

  const _ErrorList({required this.messages});

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      shrinkWrap: true,
      itemCount: messages.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (context, index) => SelectableText(
        messages[index],
        style: TextStyle(color: Theme.of(context).colorScheme.error),
      ),
    );
  }
}

class _Actions extends StatelessWidget {
  final bool canImport;
  final bool nothingToImport;

  const _Actions({required this.canImport, required this.nothingToImport});

  @override
  Widget build(BuildContext context) {
    if (!canImport) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (nothingToImport)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text('Everything in the file is already here',
                  style: TextStyle(color: AppColors.of(context).textSecondary)),
            ),
          OutlinedButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Close'),
          ),
        ],
      );
    }

    return Row(
      children: [
        Expanded(
          child: OutlinedButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Import'),
          ),
        ),
      ],
    );
  }
}
