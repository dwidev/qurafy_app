import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';

class ReadingSpeedInsightCard extends StatelessWidget {
  final double averageMinutesPerPage;
  final String primeTimeWindow;

  const ReadingSpeedInsightCard({
    super.key,
    required this.averageMinutesPerPage,
    required this.primeTimeWindow,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Container(
      padding: QurafySpacing.all4,
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.edgeSoft, width: 1),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(LucideIcons.timer, size: 14, color: colors.muted),
                    const SizedBox(width: 6),
                    Text(
                      'KECEPATAN',
                      style: typography.caption.copyWith(
                        color: colors.faint,
                        fontSize: 10.0,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  '$averageMinutesPerPage mnt / hal',
                  style: typography.body.copyWith(
                    fontWeight: FontWeight.bold,
                    color: colors.ink,
                    fontSize: 14.0,
                  ),
                ),
              ],
            ),
          ),
          Container(width: 1, height: 32, color: colors.edgeSoft),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(left: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(LucideIcons.sunrise, size: 14, color: colors.muted),
                      const SizedBox(width: 6),
                      Text(
                        'WAKTU UTAMA',
                        style: typography.caption.copyWith(
                          color: colors.faint,
                          fontSize: 10.0,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    primeTimeWindow,
                    style: typography.body.copyWith(
                      fontWeight: FontWeight.bold,
                      color: colors.ink,
                      fontSize: 14.0,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
