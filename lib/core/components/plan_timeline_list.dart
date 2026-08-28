import 'package:flutter/material.dart';
import 'package:qurafy_app/core/design_system/colors.dart';
import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/design_system/typography.dart';
import 'chip.dart';

enum TimelineItemStatus {
  completed,
  missed,
  inProgress,
  pending,
}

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

  const PlanTimelineList({
    super.key,
    required this.items,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<QurafyColors>()!;
    final typography = Theme.of(context).extension<QurafyTypography>()!;

    return Container(
      color: colors.paper, // Flat card container background paper
      child: ListView.separated(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: items.length,
        separatorBuilder: (context, index) => Divider(color: colors.edgeSoft, height: 1),
        itemBuilder: (context, index) {
          final item = items[index];
          final isInProgress = item.status == TimelineItemStatus.inProgress;

          Widget trailingWidget = const SizedBox.shrink();

          if (item.status == TimelineItemStatus.completed) {
            trailingWidget = const QurafyChip(
              label: 'COMPLETED',
              variant: QurafyChipVariant.completed,
              shape: QurafyChipShape.pill,
              icon: Icon(Icons.check, size: 10, color: Colors.transparent),
            );
          } else if (item.status == TimelineItemStatus.missed) {
            trailingWidget = const QurafyChip(
              label: 'MISSED',
              variant: QurafyChipVariant.missed,
              shape: QurafyChipShape.pill,
            );
          } else if (isInProgress) {
            trailingWidget = const QurafyChip(
              label: 'TODAY',
              variant: QurafyChipVariant.activeToday,
              shape: QurafyChipShape.pill,
            );
          }

          return Container(
            padding: const EdgeInsets.symmetric(vertical: QurafySpacing.space4),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 12,
                  backgroundColor: isInProgress ? colors.accent : colors.edgeSoft,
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
