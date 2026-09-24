import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/extensions/context_extension.dart';

class ScheduleFilterSheet extends StatelessWidget {
  final String activeFilter;
  final int totalCount;
  final int upcomingCount;
  final int completedCount;
  final ValueChanged<String> onFilterSelected;

  const ScheduleFilterSheet({
    super.key,
    required this.activeFilter,
    required this.totalCount,
    required this.upcomingCount,
    required this.completedCount,
    required this.onFilterSelected,
  });

  static Future<void> show(
    BuildContext context, {
    required String activeFilter,
    required int totalCount,
    required int upcomingCount,
    required int completedCount,
    required ValueChanged<String> onFilterSelected,
  }) {
    final colors = context.colors;

    return showModalBottomSheet(
      context: context,
      backgroundColor: colors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (modalContext) {
        return ScheduleFilterSheet(
          activeFilter: activeFilter,
          totalCount: totalCount,
          upcomingCount: upcomingCount,
          completedCount: completedCount,
          onFilterSelected: (newFilter) {
            Navigator.pop(modalContext);
            onFilterSelected(newFilter);
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: colors.edge,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: Text(
                'Filter Jadwal Perjalanan',
                style: typography.body.copyWith(
                  fontWeight: FontWeight.bold,
                  color: colors.ink,
                  fontSize: 15.0,
                ),
              ),
            ),
            const SizedBox(height: 8),
            _buildMenuItem(
              title: 'Semua Jadwal',
              count: totalCount,
              status: 'all',
              isSelected: activeFilter == 'all',
              colors: colors,
              typography: typography,
              onTap: () => onFilterSelected('all'),
            ),
            _buildMenuItem(
              title: 'Sisa Target',
              count: upcomingCount,
              status: 'upcoming',
              isSelected: activeFilter == 'upcoming',
              colors: colors,
              typography: typography,
              onTap: () => onFilterSelected('upcoming'),
            ),
            _buildMenuItem(
              title: 'Target Selesai',
              count: completedCount,
              status: 'completed',
              isSelected: activeFilter == 'completed',
              colors: colors,
              typography: typography,
              onTap: () => onFilterSelected('completed'),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Widget _buildMenuItem({
    required String title,
    required int count,
    required String status,
    required bool isSelected,
    required dynamic colors,
    required dynamic typography,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected
              ? colors.accent.withValues(alpha: 0.08)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Icon(
                  isSelected ? LucideIcons.checkCircle2 : LucideIcons.circle,
                  size: 16,
                  color: isSelected ? colors.accent : colors.muted,
                ),
                const SizedBox(width: 12),
                Text(
                  title,
                  style: typography.body.copyWith(
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                    color: isSelected ? colors.accent : colors.ink,
                    fontSize: 14.0,
                  ),
                ),
              ],
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: isSelected ? colors.accent : colors.edgeSoft,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '$count',
                style: typography.caption.copyWith(
                  fontWeight: FontWeight.bold,
                  color: isSelected ? colors.onAccent : colors.muted,
                  fontSize: 11.0,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
