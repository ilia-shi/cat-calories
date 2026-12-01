import 'package:flutter/material.dart';

/// Form fields in rows, each row splitting its width evenly, with [gap]
/// between rows and between fields. The one place form spacing comes from.
class FieldGrid extends StatelessWidget {
  static const double gap = 12;

  /// One to three fields per row.
  final List<List<Widget>> rows;

  const FieldGrid({super.key, required this.rows});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < rows.length; i++) ...[
          if (i > 0) const SizedBox(height: gap),
          _row(rows[i]),
        ],
      ],
    );
  }

  Widget _row(List<Widget> fields) {
    if (fields.length == 1) {
      return fields.single;
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < fields.length; i++) ...[
          if (i > 0) const SizedBox(width: gap),
          Expanded(child: fields[i]),
        ],
      ],
    );
  }
}
