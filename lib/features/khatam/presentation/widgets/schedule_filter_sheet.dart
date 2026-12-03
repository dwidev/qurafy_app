import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/extensions/context_extension.dart';
import '../../domain/entities/schedule_filter.dart';

class ScheduleFilterSheet extends StatelessWidget {
  final String activeFilter;
  final int totalCount;
  final int upcomingCount;
  final int completedCount;

  /// Opsi "Hari ini" hanya ditawarkan saat penyaringan itu bermakna — lihat
  /// `_isTodayFilterAvailable` di halaman rencana.
  final bool showTodayOption;
  final ValueChanged<String> onFilterSelected;

  const ScheduleFilterSheet({
    super.key,
    required this.activeFilter,
    required this.totalCount,
    required this.upcomingCount,
    required this.completedCount,
    this.showTodayOption = true,
    required this.onFilterSelected,
  });

  static Future<void> show(
    BuildContext context, {
    required String activeFilter,
    required int totalCount,
    required int upcomingCount,
    required int completedCount,
    bool showTodayOption = true,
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
          showTodayOption: showTodayOption,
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
    final l10n = context.l10n;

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
                l10n.khatamFilterSheetTitle,
                style: typography.body.copyWith(
                  fontWeight: FontWeight.bold,
                  color: colors.ink,
                  fontSize: 15.0,
                ),
              ),
            ),
            const SizedBox(height: 8),
            // "Hari ini" sengaja tanpa angka: jumlahnya bergantung zona waktu
            // perangkat dan hari yang sedang berjalan, dan angka yang meleset
            // lebih membingungkan daripada tidak ada angka.
            if (showTodayOption)
              _buildMenuItem(
                title: l10n.khatamFilterToday,
                icon: LucideIcons.calendarDays,
                value: ScheduleFilter.today,
                isSelected: activeFilter == ScheduleFilter.today,
                colors: colors,
                typography: typography,
                onTap: () => onFilterSelected(ScheduleFilter.today),
              ),
            _buildMenuItem(
              title: l10n.khatamFilterAllSchedules,
              count: totalCount,
              value: ScheduleFilter.all,
              isSelected: activeFilter == ScheduleFilter.all,
              colors: colors,
              typography: typography,
              onTap: () => onFilterSelected(ScheduleFilter.all),
            ),
            _buildMenuItem(
              title: l10n.khatamFilterRemainingTargets,
              count: upcomingCount,
              value: ScheduleFilter.upcoming,
              isSelected: activeFilter == ScheduleFilter.upcoming,
              colors: colors,
              typography: typography,
              onTap: () => onFilterSelected(ScheduleFilter.upcoming),
            ),
            _buildMenuItem(
              title: l10n.khatamFilterCompletedTargets,
              count: completedCount,
              value: ScheduleFilter.completed,
              isSelected: activeFilter == ScheduleFilter.completed,
              colors: colors,
              typography: typography,
              onTap: () => onFilterSelected(ScheduleFilter.completed),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Widget _buildMenuItem({
    required String title,
    required String value,
    required bool isSelected,
    required dynamic colors,
    required dynamic typography,
    required VoidCallback onTap,
    int? count,
    IconData? icon,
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
                  icon ??
                      (isSelected
                          ? LucideIcons.checkCircle2
                          : LucideIcons.circle),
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
            if (count != null)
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
