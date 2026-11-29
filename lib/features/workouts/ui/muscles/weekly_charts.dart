import 'package:cat_calories/common/theme/colors.dart';
import 'package:cat_calories_core/features/workouts/domain/set_format.dart';
import 'package:flutter/material.dart';

const double _chartHeight = 72;

/// One line of a [WeeklyLineChart]: a value per window, null when unknown.
final class ChartSeries {
  final String label;
  final List<double?> values;
  final Color color;

  const ChartSeries(this.label, this.values, this.color);
}

/// Left and right sets per window as paired bars, oldest window first.
class WeeklyBarsChart extends StatelessWidget {
  final List<double> left;
  final List<double> right;

  const WeeklyBarsChart({super.key, required this.left, required this.right});

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;

    return SizedBox(
      height: _chartHeight,
      width: double.infinity,
      child: CustomPaint(
        painter: _BarsPainter(
          left,
          right,
          primary,
          AppColors.of(context).tintedSurface(primary, alpha: 0.45),
          AppColors.of(context).border,
        ),
      ),
    );
  }
}

class _BarsPainter extends CustomPainter {
  final List<double> left;
  final List<double> right;
  final Color leftColor;
  final Color rightColor;
  final Color baseline;

  _BarsPainter(
      this.left, this.right, this.leftColor, this.rightColor, this.baseline);

  @override
  void paint(Canvas canvas, Size size) {
    final top = [...left, ...right].fold<double>(1, (a, b) => b > a ? b : a);
    final slot = size.width / left.length;
    final bar = slot / 2 - 3;
    for (var i = 0; i < left.length; i++) {
      for (final (offset, value, color) in [
        (2.0, left[i], leftColor),
        (slot / 2 + 1, right[i], rightColor),
      ]) {
        final height = size.height * value / top;
        canvas.drawRect(
          Rect.fromLTWH(i * slot + offset, size.height - height, bar, height),
          Paint()..color = color,
        );
      }
    }
    canvas.drawLine(Offset(0, size.height), Offset(size.width, size.height),
        Paint()..color = baseline);
  }

  @override
  bool shouldRepaint(_BarsPainter old) =>
      old.left != left || old.right != right;
}

/// Lines of values per window on the same axis as [WeeklyBarsChart], each
/// chart scaled to its own range. Gaps where a value is unknown.
class WeeklyLineChart extends StatelessWidget {
  final List<ChartSeries> series;

  const WeeklyLineChart({super.key, required this.series});

  @override
  Widget build(BuildContext context) {
    final known = [
      for (final line in series)
        for (final value in line.values)
          if (value != null) value,
    ];
    if (known.isEmpty) {
      return SizedBox(
        height: 24,
        child: Text('Not measured',
            style: TextStyle(color: AppColors.of(context).textTertiary)),
      );
    }
    final low = known.reduce((a, b) => a < b ? a : b);
    final high = known.reduce((a, b) => a > b ? a : b);
    final style =
        TextStyle(fontSize: 11, color: AppColors.of(context).textSecondary);

    return Row(
      children: [
        Expanded(
          child: SizedBox(
            height: _chartHeight,
            child: CustomPaint(painter: _LinePainter(series, low, high)),
          ),
        ),
        const SizedBox(width: 8),
        Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(formatNumber(high), style: style),
            const SizedBox(height: _chartHeight - 32),
            Text(formatNumber(low), style: style),
          ],
        ),
      ],
    );
  }
}

class _LinePainter extends CustomPainter {
  final List<ChartSeries> series;
  final double low;
  final double high;

  _LinePainter(this.series, this.low, this.high);

  @override
  void paint(Canvas canvas, Size size) {
    final span = high - low == 0 ? 1 : high - low;
    for (final line in series) {
      final slot = size.width / line.values.length;
      final paint = Paint()
        ..color = line.color
        ..strokeWidth = 2
        ..style = PaintingStyle.stroke;
      Offset? previous;
      for (var i = 0; i < line.values.length; i++) {
        final value = line.values[i];
        if (value == null) {
          previous = null;
          continue;
        }
        final point = Offset(i * slot + slot / 2,
            size.height - 4 - (size.height - 8) * (value - low) / span);
        if (previous != null) {
          canvas.drawLine(previous, point, paint);
        }
        canvas.drawCircle(point, 3, Paint()..color = line.color);
        previous = point;
      }
    }
  }

  @override
  bool shouldRepaint(_LinePainter old) =>
      old.series != series || old.low != low || old.high != high;
}
