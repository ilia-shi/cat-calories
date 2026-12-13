import 'package:cat_calories/common/widgets/scale/scale_weight_controller.dart';
import 'package:cat_calories_core/features/scale/domain/scale_connection.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_scale_connection.dart';

void main() {
  late FakeScaleConnection scale;
  late List<double> field;
  late ScaleWeightController controller;

  ScaleWeightController create({FakeScaleConnection? connection}) {
    final c = ScaleWeightController(
      connection: connection,
      useLocator: false,
      onWeight: field.add,
    )..attach();
    return c;
  }

  setUp(() {
    scale = FakeScaleConnection();
    field = [];
    controller = create(connection: scale);
  });

  tearDown(() => controller.dispose());

  group('Live weight in both directions', () {
    test('food added fills the field with the weight', () {
      scale.emit(45.0);
      expect(field.last, 45.0);
      expect(controller.reading!.grams, 45.0);
    });

    test('food taken out fills the field with the absolute weight', () {
      scale.emit(-12.3);
      expect(field.last, 12.3);
      expect(controller.reading!.grams, -12.3);
    });

    test('rounds to 0.1 g', () {
      scale.emit(-12.345);
      expect(field.last, 12.3);
    });

    test('a return to zero keeps the field', () {
      scale.emit(45.0);
      scale.emit(0.0);
      scale.emit(-0.1);
      expect(field, [45.0]);
    });

    test('a reading already on the scale fills the field on attach', () {
      final early = FakeScaleConnection()..emit(39.4);
      field.clear();
      final c = create(connection: early);
      expect(field, [39.4]);
      c.dispose();
    });

    test('settling readings are marked', () {
      scale.emit(20, stable: false);
      expect(controller.reading!.isStable, isFalse);
    });
  });

  group('Manual input wins', () {
    test('after stopFollowing readings no longer fill the field', () {
      scale.emit(182.4);
      controller.stopFollowing();
      scale.emit(190.0);
      expect(field, [182.4]);
      expect(controller.fieldFromScale, isFalse);
    });
  });

  group('Saving a weight from the scale', () {
    test('a stable reading is saved and asks for a tare', () async {
      scale.emit(-12.3);
      final save = await controller.weightForSave();
      expect(save.settled, isTrue);
      expect(save.grams, 12.3);
      expect(save.fromScale, isTrue);
    });

    test('a moving reading waits for it to settle', () async {
      scale.emit(-10, stable: false);
      final future = controller.weightForSave();
      scale.emit(-12.3, stable: true);
      final save = await future;
      expect(save.grams, 12.3);
      expect(field.last, 12.3);
    });

    test('no settled reading within the timeout saves nothing', () async {
      final quick = ScaleWeightController(
        connection: scale,
        useLocator: false,
        onWeight: field.add,
        settleTimeout: const Duration(milliseconds: 20),
      )..attach();
      scale.emit(-10, stable: false);
      final save = await quick.weightForSave();
      expect(save.settled, isFalse);
      expect(quick.notice, ScaleWeightController.notSettledMessage);
      quick.dispose();
    });

    test('a typed weight is saved at once without a tare', () async {
      scale.emit(-10, stable: false);
      controller.stopFollowing();
      final save = await controller.weightForSave();
      expect(save.settled, isTrue);
      expect(save.grams, isNull);
      expect(save.fromScale, isFalse);
    });

    test('food lifted after weighing keeps the weighed value', () async {
      scale.emit(45.0);
      scale.emit(0.0);
      final save = await controller.weightForSave();
      expect(save.settled, isTrue);
      expect(save.grams, isNull);
      expect(save.fromScale, isTrue);
    });

    test('a lost connection keeps the last weight and saves it as typed', () async {
      scale.emit(45.0);
      scale.setStatus(ScaleStatus.notFound);
      final save = await controller.weightForSave();
      expect(save.settled, isTrue);
      expect(save.fromScale, isFalse);
    });
  });

  group('Tare after OK', () {
    test('requires a stable reading', () async {
      expect(await controller.tareAfterSave(), isTrue);
      expect(scale.tareCalls, [true]);
    });

    test('reports a tare that could not run', () async {
      scale.tareOutcome = TareOutcome.notSettled;
      expect(await controller.tareAfterSave(), isFalse);
    });
  });

  group('Tare button', () {
    test('sends a tare that does not require a stable reading', () async {
      await controller.tare();
      expect(scale.tareCalls, [false]);
    });
  });

  group('Visibility', () {
    test('hidden without a connection', () {
      final c = create();
      expect(c.isVisible, isFalse);
      c.dispose();
    });

    test('hidden when no scale is paired', () {
      scale.setStatus(ScaleStatus.notPaired);
      expect(controller.isVisible, isFalse);
    });

    test('shown while searching', () {
      scale.setStatus(ScaleStatus.searching);
      expect(controller.isVisible, isTrue);
      expect(controller.reading, isNull);
    });
  });
}
