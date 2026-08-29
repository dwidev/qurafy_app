import 'package:flutter/material.dart';

import 'package:qurafy_app/core/design_system/spacing.dart';

import 'package:qurafy_app/core/widgets/chips/qf_chip.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';

enum TimelineItemStatus { completed, missed, inProgress, pending }

class TimelineItem {
  final int dayNumber;
  final String range;
  final String date;
  final TimelineItemStatus status;

  const TimelineItem({
    required this.dayNumber,
    required this.range,
    required this.date,
    required this.status,
  });
}

class PlanTimelineList extends StatelessWidget {
  final List<TimelineItem> items;

  const PlanTimelineList({super.key, required this.items});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Container(
      color: colors.paper, // Flat card container background paper
      child: ListView.separated(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: items.length,
        separatorBuilder: (context, index) =>
            Divider(color: colors.edgeSoft, height: 1),
        itemBuilder: (context, index) {
          final item = items[index];
          final isInProgress = item.status == TimelineItemStatus.inProgress;

          Widget trailingWidget = const SizedBox.shrink();

          if (item.status == TimelineItemStatus.completed) {
            trailingWidget = const QfChip(
              label: 'COMPLETED',
              variant: QfChipVariant.completed,
              shape: QfChipShape.pill,
              icon: Icon(Icons.check, size: 10, color: Colors.transparent),
            );
          } else if (item.status == TimelineItemStatus.missed) {
            trailingWidget = const QfChip(
              label: 'MISSED',
              variant: QfChipVariant.missed,
              shape: QfChipShape.pill,
            );
          } else if (isInProgress) {
            trailingWidget = const QfChip(
              label: 'TODAY',
              variant: QfChipVariant.activeToday,
              shape: QfChipShape.pill,
            );
          }

          return Container(
            padding: const EdgeInsets.symmetric(vertical: QurafySpacing.space4),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 12,
                  backgroundColor: isInProgress
                      ? colors.accent
                      : colors.edgeSoft,
                  child: Text(
                    '${item.dayNumber}',
                    style: typography.caption.copyWith(
                      color: isInProgress ? colors.onAccent : colors.ink,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: QurafySpacing.space3),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.range,
                        style: typography.body.copyWith(
                          fontWeight: FontWeight.w500,
                          color: colors.ink,
                        ),
                      ),
                      Text(
                        item.date,
                        style: typography.caption.copyWith(color: colors.faint),
                      ),
                    ],
                  ),
                ),
                trailingWidget,
              ],
            ),
          );
        },
      ),
    );
  }
}
