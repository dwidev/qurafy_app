import 'package:flutter/material.dart';

import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/qf_skeleton.dart';

class ScheduleTimelineSkeleton extends StatelessWidget {
  const ScheduleTimelineSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 9.0),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(12.0),
        border: Border.all(color: colors.edgeSoft, width: 1.0),
      ),
      child: const Row(
        children: [
          QfSkeleton(width: 38.0, height: 40.0, borderRadius: 9.0),
          SizedBox(width: 11.0),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                QfSkeleton(width: 170.0, height: 14.0, borderRadius: 4.0),
                SizedBox(height: 5.0),
                QfSkeleton(width: 120.0, height: 11.0, borderRadius: 3.0),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
