import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/widgets/cards/qf_surface_card.dart';

/// Satu tujuan di menu pintasan atas dashboard.
///
/// [route] null berarti tujuannya belum ada: kartu tetap tampil sebagai
/// penanda, tapi tidak bisa ditekan.
class DashboardShortcutItem {
  final String label;
  final IconData icon;
  final String? route;

  const DashboardShortcutItem({
    required this.label,
    required this.icon,
    this.route,
  });
}

/// Empat kartu pintasan di puncak dashboard, tepat di atas kartu Jadwal/Habit.
///
/// Tiap tujuan punya kartunya sendiri agar mudah ditekan, dan isinya sengaja
/// datar tanpa gradasi: jatah satu massa gelap per layar sudah dipakai kartu
/// rencana. Fitur yang sudah punya tab, terpasang di header, atau tampil
/// sebagai tile statistik tidak diulang di sini.
class DashboardShortcutMenu extends StatelessWidget {
  final ValueChanged<String> onTap;

  const DashboardShortcutMenu({super.key, required this.onTap});

  static const List<DashboardShortcutItem> items = [
    DashboardShortcutItem(
      label: 'Murottal',
      icon: LucideIcons.headphones,
      route: AppRouter.mediaPlayerPath,
    ),
    DashboardShortcutItem(
      label: 'Tersimpan',
      icon: LucideIcons.bookmark,
      route: AppRouter.bookmarksPath,
    ),
    DashboardShortcutItem(
      label: 'Zikir',
      icon: LucideIcons.circleDot,
      route: AppRouter.zikirCounterPath,
    ),
    DashboardShortcutItem(label: 'Doa', icon: LucideIcons.handHeart),
  ];

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) const SizedBox(width: QurafySpacing.space2),
            Expanded(
              child: _ShortcutCard(item: items[i], onTap: onTap),
            ),
          ],
        ],
      ),
    );
  }
}

class _ShortcutCard extends StatelessWidget {
  final DashboardShortcutItem item;
  final ValueChanged<String> onTap;

  const _ShortcutCard({required this.item, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;
    final route = item.route;

    return QfSurfaceCard(
      radius: 16.0,
      onTap: route == null ? null : () => onTap(route),
      padding: const EdgeInsets.symmetric(
        horizontal: QurafySpacing.space1,
        vertical: QurafySpacing.space3,
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 36.0,
            height: 36.0,
            decoration: BoxDecoration(
              color: colors.edgeSoft,
              borderRadius: BorderRadius.circular(10.0),
            ),
            child: Icon(
              item.icon,
              size: 18.0,
              color: route == null ? colors.faint : colors.ink,
            ),
          ),
          const SizedBox(height: QurafySpacing.space2),
          Text(
            item.label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: typo.caption.copyWith(
              fontSize: 11.0,
              fontWeight: FontWeight.w500,
              color: route == null ? colors.faint : colors.muted,
            ),
          ),
        ],
      ),
    );
  }
}
