import 'dart:async';

import 'package:cat_calories/common/theme/colors.dart';
import 'package:cat_calories_core/features/workouts/domain/set_format.dart';
import 'package:cat_calories_core/features/workouts/domain/workout.dart';
import 'package:flutter/material.dart';

/// `rest 1:12`: the live time since [lastSetAt], updated every second; nothing
/// while [restElapsed] has nothing to show.
class RestStopwatch extends StatefulWidget {
  final String label;
  final DateTime? lastSetAt;
  final DateTime Function() now;
  final TextAlign textAlign;

  /// Around the text only, so a hidden stopwatch takes no space.
  final EdgeInsetsGeometry padding;

  const RestStopwatch({
    super.key,
    required this.label,
    required this.lastSetAt,
    required this.now,
    this.textAlign = TextAlign.start,
    this.padding = EdgeInsets.zero,
  });

  @override
  State<RestStopwatch> createState() => _RestStopwatchState();
}

class _RestStopwatchState extends State<RestStopwatch> {
  late final Timer _timer;

  @override
  void initState() {
    super.initState();
    _timer =
        Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final elapsed = restElapsed(widget.lastSetAt, widget.now());
    if (elapsed == null) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: widget.padding,
      child: Text(
        '${widget.label} ${formatStopwatch(elapsed)}',
        textAlign: widget.textAlign,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: AppColors.of(context).textSecondary,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}
