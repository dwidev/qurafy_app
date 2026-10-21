import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/extensions/context_extension.dart';

class PlanTimelineHeader extends StatelessWidget {
  final String activeFilter;
  final String activeFilterLabel;
  final VoidCallback onClearFilter;
  final VoidCallback onOpenFilterMenu;

  const PlanTimelineHeader({
    super.key,
    required this.activeFilter,
    required this.activeFilterLabel,
    required this.onClearFilter,
    required this.onOpenFilterMenu,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Rencana Perjalanan',
              style: typography.caption.copyWith(
                color: colors.faint,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.2,
              ),
            ),
            if (activeFilter != 'all') ...[
              const SizedBox(width: 8),
              InkWell(
                onTap: onClearFilter,
                borderRadius: BorderRadius.circular(100),
                child: Container(
                  padding: const EdgeInsets.fromLTRB(8, 2, 6, 2),
                  decoration: BoxDecoration(
                    color: colors.accent.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(100),
                    border: Border.all(
                      color: colors.accent.withValues(alpha: 0.3),
                      width: 1.0,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        activeFilterLabel,
                        style: typography.caption.copyWith(
                          color: colors.accent,
                          fontSize: 10.5,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(LucideIcons.x, size: 11.0, color: colors.accent),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
        InkWell(
          onTap: onOpenFilterMenu,
          borderRadius: BorderRadius.circular(10),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: activeFilter != 'all'
                  ? colors.accent.withValues(alpha: 0.12)
                  : colors.edgeSoft,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: activeFilter != 'all'
                    ? colors.accent.withValues(alpha: 0.3)
                    : Colors.transparent,
                width: 1,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  LucideIcons.listFilter,
                  size: 14,
                  color: activeFilter != 'all' ? colors.accent : colors.body,
                ),
                const SizedBox(width: 5),
                Text(
                  'Filter',
                  style: typography.caption.copyWith(
                    color: activeFilter != 'all' ? colors.accent : colors.body,
                    fontWeight: FontWeight.bold,
                    fontSize: 11.5,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
