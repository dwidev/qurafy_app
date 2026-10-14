import 'package:flutter/material.dart';

import '../../../../core/design_system/spacing.dart';

class HomeDashboardBody extends StatelessWidget {
  final bool hasPlan;
  final bool hasGroup;
  final Widget? emptyState;
  final Widget? planSection;
  final Widget? groupInvite;
  final Widget? groupCard;
  final Widget? statsSection;
  final Widget? inspiration;

  const HomeDashboardBody({
    super.key,
    required this.hasPlan,
    required this.hasGroup,
    this.emptyState,
    this.planSection,
    this.groupInvite,
    this.groupCard,
    this.statsSection,
    this.inspiration,
  });

  @override
  Widget build(BuildContext context) {
    if (!hasPlan && !hasGroup) {
      return emptyState ?? const SizedBox.shrink();
    }

    final showsStats = statsSection != null || inspiration != null;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: QurafySpacing.space4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (hasPlan) ...[
            ?planSection,
          ] else if (groupInvite != null) ...[
            groupInvite!,
          ],

          if (showsStats) ...[
            if (hasPlan || groupInvite != null || groupCard != null)
              const SizedBox(height: QurafySpacing.space4),
            ?statsSection,
          ],

          if (groupCard != null) ...[
            if (hasPlan || groupInvite != null)
              const SizedBox(height: QurafySpacing.space4),
            groupCard!,
          ],

          if (inspiration != null) ...[
            if (hasPlan ||
                groupInvite != null ||
                showsStats ||
                groupCard != null)
              const SizedBox(height: QurafySpacing.space4),
            inspiration!,
          ],

          const SizedBox(height: QurafySpacing.space6),
        ],
      ),
    );
  }
}
