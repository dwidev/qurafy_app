import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/widgets/cards/qf_surface_card.dart';

/// Satu tujuan di menu pintasan atas dashboard.
///
/// [route] null berarti tujuannya belum ada: kartu tetap tampil sebagai
/// penanda, tapi tidak bisa ditekan. [showsReciterFacepile] menukar ikon kecil
/// dengan tumpukan avatar qari populer — dipakai pintasan murottal.
class DashboardShortcutItem {
  final String label;
  final IconData icon;
  final String? route;
  final bool showsReciterFacepile;

  const DashboardShortcutItem({
    required this.label,
    required this.icon,
    this.route,
    this.showsReciterFacepile = false,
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
      showsReciterFacepile: true,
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
    DashboardShortcutItem(
      label: 'Hafalan',
      icon: LucideIcons.bookOpen,
      route: AppRouter.hifzPath,
    ),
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
    final enabled = route != null;

    // Siluet ikon besar abu lembut di sudut kanan bawah jadi penanda kartu;
    // ikon kecil berwarna aksen di kiri atas menjaga makna tujuannya.
    return QfSurfaceCard(
      radius: 16.0,
      shadow: const [],
      onTap: enabled ? () => onTap(route) : null,
      padding: EdgeInsets.zero,
      child: Stack(
        children: [
          Positioned(
            right: -8.0,
            bottom: -10.0,
            child: Icon(
              item.icon,
              size: 56.0,
              color: colors.edge.withAlpha(100),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: SizedBox(
              width: double.infinity,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (item.showsReciterFacepile)
                    const _ReciterFacepile()
                  else
                    Icon(
                      item.icon,
                      size: 15.0,
                      color: enabled ? colors.accent : colors.faint,
                    ),
                  SizedBox(height: QurafySpacing.space1),
                  Text(
                    item.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: typo.caption.copyWith(
                      fontSize: 11.0,
                      fontWeight: FontWeight.w600,
                      color: enabled ? colors.ink : colors.faint,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Tumpukan avatar qari populer: Maher al-Muaiqly, Sa'd al-Ghamidi, dan
/// Yasser ad-Dussary — id sesuai `assets/images/reciters/{id}.jpg`.
///
/// Ketiganya dipilih karena paling dikenal pengguna aplikasi Quran, bukan
/// qari yang sedang aktif. Bingkai `surface` memisahkan tiap lingkaran.
class _ReciterFacepile extends StatelessWidget {
  static const List<int> _reciterIds = [159, 13, 97];
  static const double _diameter = 18.0;
  static const double _overlap = 6.0;

  const _ReciterFacepile();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final step = _diameter - _overlap;

    return SizedBox(
      width: _diameter + step * (_reciterIds.length - 1),
      height: _diameter,
      child: Stack(
        children: [
          for (var i = 0; i < _reciterIds.length; i++)
            Positioned(
              left: i * step,
              child: Container(
                width: _diameter,
                height: _diameter,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: colors.surface, width: 1.5),
                ),
                child: ClipOval(
                  child: Image.asset(
                    'assets/images/reciters/${_reciterIds[i]}.jpg',
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => Container(
                      color: colors.edgeSoft,
                      alignment: Alignment.center,
                      child: Icon(
                        LucideIcons.mic,
                        size: _diameter * 0.5,
                        color: colors.muted,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
