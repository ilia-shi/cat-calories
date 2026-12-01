import 'package:cat_calories/common/widgets/form/field_grid.dart';
import 'package:cat_calories/common/widgets/form/labeled_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('labels sit above their fields and rows are a gap apart',
      (tester) async {
    final time = TextEditingController();
    final note = TextEditingController();
    addTearDown(time.dispose);
    addTearDown(note.dispose);

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: FieldGrid(rows: [
          [LabeledField(label: 'Time', controller: time, hint: '1:13')],
          [LabeledField(label: 'Note', controller: note)],
        ]),
      ),
    ));

    final timeLabel = tester.getRect(find.text('Time'));
    final timeField = tester.getRect(find.byType(TextField).first);
    final noteLabel = tester.getRect(find.text('Note'));
    expect(timeLabel.bottom, lessThanOrEqualTo(timeField.top));

    final firstRow = tester.getRect(find.byType(LabeledField).first);
    final secondRow = tester.getRect(find.byType(LabeledField).last);
    expect(secondRow.top - firstRow.bottom, FieldGrid.gap);
    expect(noteLabel.top, greaterThanOrEqualTo(secondRow.top));
  });

  testWidgets('a multiline field takes new lines and grows like a textarea',
      (tester) async {
    final note = TextEditingController();
    addTearDown(note.dispose);

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: LabeledField.multiline(label: 'Note', controller: note),
      ),
    ));

    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.keyboardType, TextInputType.multiline);
    expect(field.minLines, 3);
    expect(field.maxLines, isNull);

    final empty = tester.getSize(find.byType(TextField)).height;
    await tester.enterText(find.byType(TextField), '1\n2\n3\n4\n5\n6');
    await tester.pump();
    expect(tester.getSize(find.byType(TextField)).height, greaterThan(empty));
  });
}
