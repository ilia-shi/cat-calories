import 'package:cat_calories/features/workouts/ui/muscles/body_map.dart';
import 'package:cat_calories/features/workouts/ui/muscles/body_map_data.dart';
import 'package:cat_calories_core/features/workouts/domain/body_measurement.dart';
import 'package:cat_calories_core/features/workouts/domain/muscle_group.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Map<BodyView, BodyViewShape> views;

  setUpAll(() async {
    views = await loadBodyViews(rootBundle);
  });

  test('every muscle region has both halves on the right side of the body', () {
    for (final shape in views.values) {
      final middle = shape.viewBox.center.dx;
      for (final region in shape.regions.where((r) => r.muscles.isNotEmpty)) {
        final left = region.personLeft.getBounds();
        final right = region.personRight.getBounds();
        expect(left.isEmpty, isFalse, reason: '${shape.view} ${region.slug}');
        expect(right.isEmpty, isFalse, reason: '${shape.view} ${region.slug}');

        // Facing the viewer the person's left is on the viewer's right.
        final leftOnViewerRight = left.center.dx > middle;
        expect(leftOnViewerRight, shape.view == BodyView.front,
            reason: '${shape.view} ${region.slug}');
      }
    }
  });

  test('every muscle group is shown by some region', () {
    final shown = {
      for (final regions in regionMuscles.values)
        for (final muscles in regions.values) ...muscles,
    };

    expect(shown, containsAll(MuscleGroup.values));
  });

  testWidgets('a tap on a region reports its muscles', (tester) async {
    tester.view.physicalSize = const Size(360, 400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    List<MuscleGroup>? tapped;

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: BodyMap(
          views: views,
          colorFor: (_, __) => null,
          onRegionTap: (muscles) => tapped = muscles,
        ),
      ),
    ));

    final front = views[BodyView.front]!;
    final chest = front.regions.firstWhere((r) => r.slug == 'chest');
    final target = chest.pathFor(MeasurementSide.left).getBounds().center;
    final paint = find.byType(CustomPaint).at(1);
    final box = tester.getRect(paint);
    final scale = box.width / front.viewBox.width;
    await tester.tapAt(box.topLeft +
        Offset((target.dx - front.viewBox.left) * scale,
            (target.dy - front.viewBox.top) * scale));

    expect(tapped, [MuscleGroup.chest]);
  });
}
