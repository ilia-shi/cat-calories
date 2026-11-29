import 'dart:convert';

import 'package:cat_calories_core/features/workouts/domain/body_measurement.dart';
import 'package:cat_calories_core/features/workouts/domain/muscle_group.dart';
import 'package:flutter/painting.dart';
import 'package:flutter/services.dart';
import 'package:path_drawing/path_drawing.dart';

enum BodyView { front, back }

/// One drawn region of a view, with the muscles it shows. A region without
/// muscles (head, hands, knees) is outline only.
final class BodyRegionShape {
  final String slug;
  final List<MuscleGroup> muscles;

  /// The person's left and right halves, and paths that belong to neither.
  final Path personLeft;
  final Path personRight;
  final Path common;

  const BodyRegionShape({
    required this.slug,
    required this.muscles,
    required this.personLeft,
    required this.personRight,
    required this.common,
  });

  Path pathFor(MeasurementSide side) =>
      side == MeasurementSide.left ? personLeft : personRight;
}

final class BodyViewShape {
  final BodyView view;
  final Rect viewBox;
  final List<BodyRegionShape> regions;

  const BodyViewShape(this.view, this.viewBox, this.regions);
}

/// Muscles shown by each region slug of the source drawing. The front deltoid
/// shows front and side delts, the back one rear and side delts; the front
/// forearm shows flexors, the back one extensors.
const Map<BodyView, Map<String, List<MuscleGroup>>> regionMuscles = {
  BodyView.front: {
    'chest': [MuscleGroup.chest],
    'obliques': [MuscleGroup.obliques],
    'abs': [MuscleGroup.abs],
    'biceps': [MuscleGroup.biceps],
    'triceps': [MuscleGroup.triceps],
    'neck': [MuscleGroup.neck],
    'trapezius': [MuscleGroup.traps],
    'deltoids': [MuscleGroup.frontDelts, MuscleGroup.sideDelts],
    'adductors': [MuscleGroup.adductors],
    'quadriceps': [MuscleGroup.quads],
    'calves': [MuscleGroup.calves],
    'forearm': [MuscleGroup.forearmFlexors],
  },
  BodyView.back: {
    'neck': [MuscleGroup.neck],
    'trapezius': [MuscleGroup.traps],
    'deltoids': [MuscleGroup.rearDelts, MuscleGroup.sideDelts],
    'upper-back': [MuscleGroup.lats, MuscleGroup.upperBack],
    'triceps': [MuscleGroup.triceps],
    'lower-back': [MuscleGroup.lowerBack],
    'forearm': [MuscleGroup.forearmExtensors],
    'gluteal': [MuscleGroup.glutes, MuscleGroup.abductors],
    'adductors': [MuscleGroup.adductors],
    'hamstring': [MuscleGroup.hamstrings],
    'calves': [MuscleGroup.calves],
  },
};

Path _join(List<dynamic> svgPaths) {
  final path = Path();
  for (final data in svgPaths) {
    path.addPath(parseSvgPathData(data as String), Offset.zero);
  }

  return path;
}

/// The source names halves by the viewer's side. Facing the viewer, the
/// person's left is on the viewer's right; from behind, sides agree.
BodyViewShape parseBodyView(BodyView view, Map<String, dynamic> json) {
  final box = (json['viewBox'] as List).cast<num>();
  final mirrored = view == BodyView.front;
  final regions = [
    for (final part in (json['parts'] as List).cast<Map<String, dynamic>>())
      BodyRegionShape(
        slug: part['slug'] as String,
        muscles: regionMuscles[view]![part['slug']] ?? const [],
        personLeft: _join(part[mirrored ? 'right' : 'left'] as List),
        personRight: _join(part[mirrored ? 'left' : 'right'] as List),
        common: _join(part['common'] as List),
      ),
  ];

  return BodyViewShape(
    view,
    Rect.fromLTWH(box[0].toDouble(), box[1].toDouble(), box[2].toDouble(),
        box[3].toDouble()),
    regions,
  );
}

Future<Map<BodyView, BodyViewShape>>? _cache;

/// Front and back views from `assets/body_map/` (MIT, see its LICENSE),
/// parsed once.
Future<Map<BodyView, BodyViewShape>> loadBodyViews([AssetBundle? bundle]) {
  return _cache ??= () async {
    final source = bundle ?? rootBundle;
    final front = await source.loadString('assets/body_map/body_front.json');
    final back = await source.loadString('assets/body_map/body_back.json');

    return {
      BodyView.front: parseBodyView(BodyView.front, jsonDecode(front)),
      BodyView.back: parseBodyView(BodyView.back, jsonDecode(back)),
    };
  }();
}
