import 'package:cat_calories/common/theme/colors.dart';
import 'package:cat_calories/common/widgets/app_card.dart';
import 'package:cat_calories/common/widgets/scale/scale_status_label.dart';
import 'package:cat_calories/common/widgets/scale/scale_weight_controller.dart';
import 'package:cat_calories_core/features/scale/domain/scale_connection.dart';
import 'package:flutter/material.dart';

/// Status, signed reading and Tare button shown next to a Weight field.
/// Renders nothing when no scale is paired.
class ScaleStatusRow extends StatelessWidget {
  final ScaleWeightController controller;

  const ScaleStatusRow({super.key, required this.controller});

  static String formatSigned(double grams) {
    final rounded = (grams * 10).round() / 10;
    if (rounded == 0) {
      return '0.0';
    }
    final sign = rounded > 0 ? '+' : '−';
    return '$sign${rounded.abs().toStringAsFixed(1)}';
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        if (!controller.isVisible) {
          return const SizedBox.shrink();
        }
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(child: _ScaleReadingText(controller: controller)),
                  _TareButton(controller: controller),
                ],
              ),
              if (controller.notice != null)
                _ScaleNotice(message: controller.notice!),
            ],
          ),
        );
      },
    );
  }
}

class _ScaleReadingText extends StatelessWidget {
  final ScaleWeightController controller;

  const _ScaleReadingText({required this.controller});

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);
    final reading = controller.reading;
    final connected = controller.status == ScaleStatus.connected;

    final String text;
    if (!connected) {
      text = 'Scale: ${scaleStatusLabel(controller.status)}';
    } else if (reading == null) {
      text = 'Scale connected';
    } else {
      final settling = reading.isStable ? '' : ' ≈';
      final manual = controller.isFollowing ? '' : ' · typed weight kept';
      text =
          'Scale ${ScaleStatusRow.formatSigned(reading.grams)} g$settling$manual';
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          connected ? Icons.scale : Icons.scale_outlined,
          size: 16,
          color: connected ? appColors.infoIcon : appColors.textTertiary,
        ),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            text,
            style: TextStyle(
              fontSize: 13,
              color:
                  connected ? appColors.textSecondary : appColors.textTertiary,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ],
    );
  }
}

class _TareButton extends StatelessWidget {
  final ScaleWeightController controller;

  const _TareButton({required this.controller});

  @override
  Widget build(BuildContext context) {
    final enabled = controller.isConnected && !controller.isTaring;
    return TextButton(
      onPressed: enabled ? controller.tare : null,
      style: TextButton.styleFrom(
        shape: AppCard.squircleBorder(radius: 10),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        minimumSize: const Size(0, 32),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      child: Text(controller.isTaring ? 'Taring…' : 'Tare'),
    );
  }
}

class _ScaleNotice extends StatelessWidget {
  final String message;

  const _ScaleNotice({required this.message});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 22, top: 2),
      child: Text(
        message,
        style: TextStyle(
          fontSize: 13,
          color: AppColors.of(context).tintedText(Colors.orange),
        ),
      ),
    );
  }
}
