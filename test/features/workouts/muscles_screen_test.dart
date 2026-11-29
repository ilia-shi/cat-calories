import 'package:cat_calories/features/workouts/ui/muscles/body_map.dart';
import 'package:cat_calories/features/workouts/ui/muscles/body_map_data.dart';
import 'package:cat_calories/features/workouts/ui/muscles/load_colors.dart';
import 'package:cat_calories/features/workouts/ui/muscles/muscle_detail_screen.dart';
import 'package:cat_calories/features/workouts/ui/muscles/muscle_tagger.dart';
import 'package:cat_calories/features/workouts/ui/muscles/muscles_cubit.dart';
import 'package:cat_calories/features/workouts/ui/muscles/muscles_screen.dart';
import 'package:cat_calories_core/features/workouts/domain/body_measurement.dart';
import 'package:cat_calories_core/features/workouts/domain/exercise.dart';
import 'package:cat_calories_core/features/workouts/domain/exercise_entry.dart';
import 'package:cat_calories_core/features/workouts/domain/exercise_set.dart';
import 'package:cat_calories_core/features/workouts/domain/muscle_group.dart';
import 'package:cat_calories_core/features/workouts/domain/muscle_load.dart';
import 'package:cat_calories_core/features/workouts/domain/workout_record.dart';
import 'package:cat_calories_core/features/workouts/domain/workout_repository_interfaces.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

class _Memory<T extends WorkoutRecord> {
  final Map<String, T> rows = {};

  Future<List<T>> findAll() async => rows.values.toList();

  Future<List<T>> fetchByProfile(String profileId) async =>
      rows.values.where((row) => row.deletedAt == null).toList();

  Future<T?> find(String id) async => rows[id];

  Future<void> save(T record) async => rows[record.id] = record;

  Future<void> delete(T record) async => rows.remove(record.id);

  Future<void> purge(String id) async => rows.remove(id);
}

class _Entries extends _Memory<ExerciseEntry>
    implements ExerciseEntryRepositoryInterface {
  @override
  Future<List<ExerciseEntry>> fetchByExercise(
          String profileId, String exerciseId) async =>
      const [];

  @override
  Future<ExerciseEntry?> findLatest(String profileId) async => null;
}

class _Exercises extends _Memory<Exercise>
    implements ExerciseRepositoryInterface {}

class _Measurements extends _Memory<BodyMeasurement>
    implements BodyMeasurementRepositoryInterface {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final now = DateTime(2026, 11, 30, 20);
  late Map<BodyView, BodyViewShape> views;
  late _Entries entries;
  late _Exercises exercises;
  late _Measurements measurements;

  setUpAll(() async => views = await loadBodyViews(rootBundle));

  setUp(() {
    entries = _Entries();
    exercises = _Exercises();
    measurements = _Measurements();
  });

  Future<MusclesCubit> pumpScreen(WidgetTester tester,
      {double height = 3000}) async {
    tester.view.physicalSize = Size(360, height);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final cubit =
        MusclesCubit(entries, exercises, measurements, 'p1', now: () => now);
    addTearDown(cubit.close);
    await cubit.load();
    await tester.pumpWidget(MaterialApp(
      home: BlocProvider.value(
        value: cubit,
        child: MusclesView(views: Future.value(views)),
      ),
    ));
    await tester.pump();

    return cubit;
  }

  Future<void> addCurls() async {
    await exercises.save(Exercise(
      id: 'curl',
      profileId: 'p1',
      name: 'Reverse wrist curl',
      muscles: [
        ExerciseMuscle.of(MuscleGroup.forearmExtensors, MuscleRole.primary),
      ],
      createdAt: now,
      updatedAt: now,
    ));
    await entries.save(ExerciseEntry(
      id: 'e1',
      profileId: 'p1',
      exerciseId: 'curl',
      performedAt: DateTime(2026, 11, 29, 18),
      sets: [
        for (var i = 0; i < 12; i++) const ExerciseSet(side: SetSide.left),
        for (var i = 0; i < 4; i++) const ExerciseSet(side: SetSide.right),
      ],
      createdAt: now,
      updatedAt: now,
    ));
  }

  test('tagging taps cycle primary, secondary, cleared', () {
    const forearm = [MuscleGroup.forearmFlexors];
    const unknown = ExerciseMuscle('serratus', MuscleRole.primary);

    final once = cycleMuscles(const [unknown], forearm);
    final twice = cycleMuscles(once, forearm);
    final thrice = cycleMuscles(twice, forearm);

    expect(once.last.role, MuscleRole.primary);
    expect(twice.last.role, MuscleRole.secondary);
    expect(thrice.map((m) => m.muscleKey), ['serratus']);
  });

  testWidgets('each side is coloured by its own sets', (tester) async {
    late BuildContext captured;
    await tester.pumpWidget(MaterialApp(home: Builder(builder: (context) {
      captured = context;
      return const SizedBox();
    })));
    const load = MuscleLoad({MuscleGroup.forearmExtensors: SideLoad(12, 4)}, 0);

    final colorFor = loadColorFor(captured, load);

    expect(colorFor([MuscleGroup.forearmExtensors], MeasurementSide.left),
        loadBandColor(captured, LoadBand.target));
    expect(colorFor([MuscleGroup.forearmExtensors], MeasurementSide.right),
        loadBandColor(captured, LoadBand.low));
  });

  testWidgets('the table shows sets, the split and a dash without a measure',
      (tester) async {
    await addCurls();
    await pumpScreen(tester);

    expect(find.text('L 12 / R 4'), findsOneWidget);
    expect(find.text('8'), findsOneWidget);
    expect(find.text('—'), findsWidgets);
  });

  testWidgets('a linked measurement is shown with its change', (tester) async {
    for (final (day, value) in [
      (DateTime(2026, 10, 4), 31.0),
      (DateTime(2026, 11, 29), 31.8),
    ]) {
      await measurements.save(BodyMeasurement.create(
        profileId: 'p1',
        kind: BodyMeasurementKind.upperArm,
        side: MeasurementSide.left,
        day: day,
        value: value,
        now: now,
      ));
    }
    await pumpScreen(tester);

    expect(find.text('L 31.8 cm (+0.8)'), findsNWidgets(2));
  });

  testWidgets('tapping a shared region offers its muscles', (tester) async {
    await pumpScreen(tester);
    final front = views[BodyView.front]!;
    final deltoid = front.regions.firstWhere((r) => r.slug == 'deltoids');
    final path = deltoid.pathFor(MeasurementSide.left);
    final bounds = path.getBounds();
    late Offset target;
    search:
    for (var y = bounds.top; y < bounds.bottom; y += 2) {
      for (var x = bounds.left; x < bounds.right; x += 2) {
        if (path.contains(Offset(x, y))) {
          target = Offset(x + 1, y + 1);
          break search;
        }
      }
    }
    final paint = find
        .descendant(
            of: find.byType(BodyMap), matching: find.byType(CustomPaint))
        .first;
    final box = tester.getRect(paint);
    final scale = box.width / front.viewBox.width;

    await tester.tapAt(box.topLeft +
        Offset((target.dx - front.viewBox.left) * scale,
            (target.dy - front.viewBox.top) * scale));
    await tester.pumpAndSettle();

    expect(find.text('Front delts'), findsWidgets);
    expect(find.text('Side delts'), findsWidgets);
    expect(find.byType(BottomSheet), findsOneWidget);
  });

  testWidgets('nothing overflows at 360 px', (tester) async {
    await addCurls();
    final cubit = await pumpScreen(tester, height: 800);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(MaterialApp(
      home: BlocProvider.value(
        value: cubit,
        child: const MuscleDetailScreen(muscle: MuscleGroup.forearmExtensors),
      ),
    ));
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.text('Reverse wrist curl · Sun 29 Nov'), findsOneWidget);
  });
}
