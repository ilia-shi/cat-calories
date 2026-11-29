import 'dart:io';

import 'package:cat_calories/common/widgets/app_bottom_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const _statusBar = 24.0;

void main() {
  Future<void> openTallSheet(WidgetTester tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    tester.view.padding = const FakeViewPadding(top: _statusBar);
    tester.view.viewPadding = const FakeViewPadding(top: _statusBar);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () => AppBottomSheet.show<void>(
              context: context,
              isScrollControlled: true,
              builder: (_) => const AppSheetBody(children: [
                Text('Exercise'),
                SizedBox(height: 2000),
              ]),
            ),
            child: const Text('open'),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  testWidgets('a tall sheet stops below the status bar', (tester) async {
    await openTallSheet(tester);

    expect(tester.getRect(find.byType(BottomSheet)).top,
        greaterThanOrEqualTo(_statusBar));
    expect(tester.getTopLeft(find.text('Exercise')).dy,
        greaterThanOrEqualTo(_statusBar));
  });

  testWidgets('it stays below when the keyboard hides the top inset',
      (tester) async {
    await openTallSheet(tester);

    tester.view.padding = FakeViewPadding.zero;
    tester.view.viewPadding = FakeViewPadding.zero;
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    await tester.pumpAndSettle();

    expect(tester.getRect(find.byType(BottomSheet)).top,
        greaterThanOrEqualTo(_statusBar));
  });

  test('no sheet is opened with showModalBottomSheet directly', () {
    final offenders = [
      for (final file in Directory('lib').listSync(recursive: true))
        if (file is File &&
            file.path.endsWith('.dart') &&
            !file.path.endsWith('app_bottom_sheet.dart') &&
            file.readAsStringSync().contains('showModalBottomSheet'))
          file.path,
    ];

    expect(offenders, isEmpty,
        reason: 'Open sheets with AppBottomSheet.show '
            '(lib/common/widgets/app_bottom_sheet.dart), which keeps them '
            'below the status bar; see docs/ui-conventions.md');
  });
}
