import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/extensions/context_extension.dart';
import '../../domain/entities/schedule_filter.dart';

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
    final l10n = context.l10n;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          // Wrap, bukan Row: label + chip filter harus turun baris sendiri saat
          // layar sempit, bukan meluber menabrak tombol Filter.
          child: Wrap(
            spacing: 8.0,
            runSpacing: 4.0,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                l10n.khatamTimelineHeaderTitle,
                style: typography.caption.copyWith(
                  color: colors.faint,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.2,
                ),
              ),
              if (activeFilter != ScheduleFilter.all)
                _ActiveFilterChip(
                  label: activeFilterLabel,
                  withIcon: activeFilter == ScheduleFilter.today,
                  onTap: onClearFilter,
                  colors: colors,
                  typography: typography,
                ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        InkWell(
          onTap: onOpenFilterMenu,
          borderRadius: BorderRadius.circular(10),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: activeFilter != ScheduleFilter.all
                  ? colors.accent.withValues(alpha: 0.12)
                  : colors.edgeSoft,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: activeFilter != ScheduleFilter.all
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
                  color: activeFilter != ScheduleFilter.all
                      ? colors.accent
                      : colors.body,
                ),
                const SizedBox(width: 5),
                Text(
                  l10n.khatamFilterLabel,
                  style: typography.caption.copyWith(
                    color: activeFilter != ScheduleFilter.all
                        ? colors.accent
                        : colors.body,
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

/// Chip filter yang sedang aktif. Tombol tutup (`×`) mengembalikan timeline ke
/// seluruh jadwal — sama seperti memilih "Semua Jadwal" dari sheet filter.
class _ActiveFilterChip extends StatelessWidget {
  final String label;
  final bool withIcon;
  final VoidCallback onTap;
  final dynamic colors;
  final dynamic typography;

  const _ActiveFilterChip({
    required this.label,
    required this.withIcon,
    required this.onTap,
    required this.colors,
    required this.typography,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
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
            if (withIcon) ...[
              Icon(LucideIcons.calendarDays, size: 11.0, color: colors.accent),
              const SizedBox(width: 4),
            ],
            Text(
              label,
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
    );
  }
}
