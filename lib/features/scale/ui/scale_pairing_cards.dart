import 'package:cat_calories/common/theme/colors.dart';
import 'package:cat_calories/common/widgets/app_card.dart';
import 'package:cat_calories/common/widgets/scale/scale_status_label.dart';
import 'package:cat_calories/features/scale/data/scale_ble_transport.dart';
import 'package:cat_calories_core/features/scale/domain/scale_connection.dart';
import 'package:flutter/material.dart';

class PairedScaleCard extends StatelessWidget {
  final String? name;
  final ScaleStatus status;
  final VoidCallback? onForget;

  const PairedScaleCard({
    super.key,
    required this.name,
    required this.status,
    required this.onForget,
  });

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);

    return AppCard(
      child: Row(
        children: [
          Icon(Icons.scale_outlined, color: appColors.textSecondary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name ?? 'No scale paired',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: appColors.textPrimary,
                  ),
                ),
                if (name != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    scaleStatusLabel(status),
                    style:
                        TextStyle(fontSize: 13, color: appColors.textSecondary),
                  ),
                ],
              ],
            ),
          ),
          if (onForget != null)
            TextButton(
              onPressed: onForget,
              style: TextButton.styleFrom(
                  shape: AppCard.squircleBorder(radius: 10)),
              child: const Text('Forget'),
            ),
        ],
      ),
    );
  }
}

class FindScaleCard extends StatelessWidget {
  final bool scanning;
  final String? problem;
  final List<ScaleCandidate> candidates;
  final VoidCallback? onScan;
  final ValueChanged<ScaleCandidate> onPick;

  const FindScaleCard({
    super.key,
    required this.scanning,
    required this.problem,
    required this.candidates,
    required this.onScan,
    required this.onPick,
  });

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Find a BOOKOO Themis Mini',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: appColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Turn the scale on and close the BOOKOO app first: the scale '
            'accepts one connection at a time.',
            style: TextStyle(fontSize: 13, color: appColors.textSecondary),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: onScan,
            style: FilledButton.styleFrom(
                shape: AppCard.squircleBorder(radius: 10)),
            icon: scanning
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.bluetooth_searching, size: 18),
            label: Text(scanning ? 'Searching…' : 'Search'),
          ),
          if (problem != null) ...[
            const SizedBox(height: 12),
            Text(problem!,
                style: TextStyle(fontSize: 13, color: appColors.infoText)),
          ],
          for (final candidate in candidates) ...[
            const SizedBox(height: 8),
            _CandidateTile(
                candidate: candidate, onTap: () => onPick(candidate)),
          ],
          if (!scanning &&
              problem == null &&
              candidates.isEmpty &&
              onScan != null) ...[
            const SizedBox(height: 12),
            Text(
              'Nothing found yet.',
              style: TextStyle(fontSize: 13, color: appColors.textTertiary),
            ),
          ],
        ],
      ),
    );
  }
}

class _CandidateTile extends StatelessWidget {
  final ScaleCandidate candidate;
  final VoidCallback onTap;

  const _CandidateTile({required this.candidate, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);

    return Material(
      color: appColors.surfaceSubtle,
      shape: AppCard.squircleBorder(radius: 10),
      child: InkWell(
        customBorder: AppCard.squircleBorder(radius: 10),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  candidate.name,
                  style: TextStyle(fontSize: 15, color: appColors.textPrimary),
                ),
              ),
              Text('Pair', style: TextStyle(color: appColors.infoText)),
            ],
          ),
        ),
      ),
    );
  }
}
