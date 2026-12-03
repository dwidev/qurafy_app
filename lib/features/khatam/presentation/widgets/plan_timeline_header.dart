import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/extensions/context_extension.dart';
import '../../domain/entities/schedule_filter.dart';

class PlanTimelineHeader extends StatelessWidget {
  final String activeFilter;
  final String activeFilterLabel;
  final VoidCallback onClearFilter;

  /// Pemicu menu filter (dropdown) yang diletakkan sejajar header section.
  final Widget? filterAction;

  const PlanTimelineHeader({
    super.key,
    required this.activeFilter,
    required this.activeFilterLabel,
    required this.onClearFilter,
    this.filterAction,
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
          // layar sempit, bukan meluber ke luar layar.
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
        if (filterAction != null) ...[const SizedBox(width: 8), filterAction!],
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
    // Material + InkWell dengan radius yang sama: splash tergambar di atas
    // permukaan chip dan ikut ter-clip, bukan kotak yang melebar keluar.
    return Material(
      color: colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(100),
        side: BorderSide(color: colors.edge),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(100),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 2, 6, 2),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (withIcon) ...[
                Icon(LucideIcons.calendarDays, size: 11.0, color: colors.muted),
                const SizedBox(width: 4),
              ],
              Text(
                label,
                style: typography.caption.copyWith(
                  color: colors.ink,
                  fontSize: 10.5,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(width: 4),
              Icon(LucideIcons.x, size: 11.0, color: colors.muted),
            ],
          ),
        ),
      ),
    );
  }
}
