import 'package:cat_calories/common/widgets/app_card.dart';
import 'package:flutter/material.dart';

Future<void> showCatalogSheet(BuildContext context, Widget sheet) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    shape: AppCard.squircleBorder(radius: 20, bottom: false),
    builder: (_) => sheet,
  );
}

/// Title, fields, an archive switch and Save, lifted above the keyboard.
class CatalogSheetFrame extends StatelessWidget {
  final String title;
  final List<Widget> fields;
  final bool archived;
  final String archiveHint;
  final ValueChanged<bool> onArchived;
  final VoidCallback onSave;

  const CatalogSheetFrame({
    super.key,
    required this.title,
    required this.fields,
    required this.archived,
    required this.archiveHint,
    required this.onArchived,
    required this.onSave,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(title, style: Theme.of(context).textTheme.titleMedium),
              ...fields,
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Archived'),
                subtitle: Text(archiveHint),
                value: archived,
                onChanged: onArchived,
              ),
              const SizedBox(height: 8),
              FilledButton(onPressed: onSave, child: const Text('Save')),
            ],
          ),
        ),
      ),
    );
  }
}

/// A labelled text field whose controller lives in the caller's state.
class CatalogTextField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String? hint;
  final int maxLines;

  const CatalogTextField({
    super.key,
    required this.controller,
    required this.label,
    this.hint,
    this.maxLines = 1,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      minLines: 1,
      maxLines: maxLines,
      textCapitalization: TextCapitalization.sentences,
      decoration: InputDecoration(labelText: label, hintText: hint),
    );
  }
}
