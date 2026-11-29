import 'package:cat_calories/common/theme/colors.dart';
import 'package:cat_calories/features/workouts/ui/muscles/body_map_data.dart';
import 'package:cat_calories_core/features/workouts/domain/body_measurement.dart';
import 'package:cat_calories_core/features/workouts/domain/muscle_group.dart';
import 'package:flutter/material.dart';

/// The fill of a region half; null leaves it as outline.
typedef RegionColor = Color? Function(
    List<MuscleGroup> muscles, MeasurementSide side);

/// Front and back views side by side, each half of the body coloured on its
/// own. Tapping a region with muscles reports them.
class BodyMap extends StatelessWidget {
  final Map<BodyView, BodyViewShape> views;
  final RegionColor colorFor;
  final ValueChanged<List<MuscleGroup>>? onRegionTap;

  const BodyMap({
    super.key,
    required this.views,
    required this.colorFor,
    this.onRegionTap,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (final view in BodyView.values)
          Expanded(
            child: _BodyViewWidget(
              shape: views[view]!,
              colorFor: colorFor,
              onRegionTap: onRegionTap,
            ),
          ),
      ],
    );
  }
}

class _BodyViewWidget extends StatelessWidget {
  final BodyViewShape shape;
  final RegionColor colorFor;
  final ValueChanged<List<MuscleGroup>>? onRegionTap;

  const _BodyViewWidget({
    required this.shape,
    required this.colorFor,
    required this.onRegionTap,
  });

  void _tap(Offset local, Size size) {
    final callback = onRegionTap;
    if (callback == null) {
      return;
    }
    final point = _BodyPainter.toViewBox(local, size, shape.viewBox);
    for (final region in shape.regions.reversed) {
      if (region.muscles.isEmpty) {
        continue;
      }
      final hit = region.personLeft.contains(point) ||
          region.personRight.contains(point) ||
          region.common.contains(point);
      if (hit) {
        callback(region.muscles);
        return;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final front = shape.view == BodyView.front;
    final label = Theme.of(context)
        .textTheme
        .labelSmall
        ?.copyWith(color: colors.textTertiary);

    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(front ? 'R' : 'L', style: label),
            Text(front ? 'Front' : 'Back', style: label),
            Text(front ? 'L' : 'R', style: label),
          ],
        ),
        AspectRatio(
          aspectRatio: shape.viewBox.width / shape.viewBox.height,
          child: LayoutBuilder(
            builder: (context, constraints) => GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapUp: (details) =>
                  _tap(details.localPosition, constraints.biggest),
              child: CustomPaint(
                size: constraints.biggest,
                painter: _BodyPainter(
                  shape: shape,
                  colorFor: colorFor,
                  outline: colors.surfaceSubtle,
                  stroke: colors.border,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _BodyPainter extends CustomPainter {
  final BodyViewShape shape;
  final RegionColor colorFor;
  final Color outline;
  final Color stroke;

  _BodyPainter({
    required this.shape,
    required this.colorFor,
    required this.outline,
    required this.stroke,
  });

  static double _scale(Size size, Rect box) =>
      size.width / box.width < size.height / box.height
          ? size.width / box.width
          : size.height / box.height;

  static Offset toViewBox(Offset local, Size size, Rect box) {
    final scale = _scale(size, box);

    return Offset(local.dx / scale + box.left, local.dy / scale + box.top);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final box = shape.viewBox;
    final scale = _scale(size, box);
    canvas
      ..save()
      ..scale(scale)
      ..translate(-box.left, -box.top);

    final border = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5 / scale
      ..color = stroke;
    for (final region in shape.regions) {
      for (final side in MeasurementSide.values) {
        final path = region.pathFor(side);
        final fill = region.muscles.isEmpty
            ? outline
            : colorFor(region.muscles, side) ?? outline;
        canvas
          ..drawPath(path, Paint()..color = fill)
          ..drawPath(path, border);
      }
      canvas
        ..drawPath(region.common, Paint()..color = outline)
        ..drawPath(region.common, border);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_BodyPainter old) =>
      old.shape != shape ||
      old.colorFor != colorFor ||
      old.outline != outline ||
      old.stroke != stroke;
}
