import 'package:flutter/material.dart';

import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/widgets/inputs/qf_field_surface.dart';

/// Tab slider Qurafy: satu track bergradasi dengan penanda yang **meluncur**
/// halus ke pilihan aktif.
///
/// Ini satu-satunya tab slider di aplikasi. Sebelumnya ada tiga versi terpisah
/// — dua pilihan di form habit, N label di layar rencana & notifikasi, dan satu
/// lagi di sheet mode fokus — dengan bahan berbeda (track datar `edgeSoft` +
/// penanda bergaris vs track bergradasi tanpa garis). Semuanya kini memakai
/// widget ini.
///
/// Track memakai bahan yang sama dengan [QfPill] dan [QfTextField]
/// (`edgeSoft` → `surface`), jadi semua kontrol pilihan terasa satu tangan.
class QfSegmentedTabs extends StatelessWidget {
  /// Label tiap pilihan, urut kiri → kanan.
  final List<String> labels;

  /// Indeks pilihan aktif.
  final int selectedIndex;

  /// Dipanggil dengan indeks baru saat pilihan berubah.
  final ValueChanged<int> onChanged;

  /// Ikon kecil di kiri label, sejajar [labels]. Null = tanpa ikon.
  ///
  /// Berguna saat label pendek tetapi maknanya lebih cepat ditangkap lewat
  /// ikon (mis. metode baca "Mushaf" / "Teks").
  final List<IconData?>? icons;

  /// Tinggi track. Default 42.
  final double height;

  const QfSegmentedTabs({
    super.key,
    required this.labels,
    required this.selectedIndex,
    required this.onChanged,
    this.icons,
    this.height = 42.0,
  }) : assert(
         icons == null || icons.length == labels.length,
         'QfSegmentedTabs: jumlah icons harus sama dengan labels.',
       );

  @override
  Widget build(BuildContext context) {
    assert(labels.isNotEmpty, 'QfSegmentedTabs butuh minimal satu label.');

    final colors = context.colors;
    final isDark = context.theme.brightness == Brightness.dark;

    final count = labels.length;
    // -1 → 1. Satu label berarti penanda diam di tengah.
    final alignX = count == 1 ? 0.0 : (selectedIndex / (count - 1)) * 2 - 1;

    return Container(
      height: height,
      padding: const EdgeInsets.all(3.0),
      decoration: BoxDecoration(
        gradient: QfFieldSurface.gradientOf(context),
        borderRadius: BorderRadius.circular(QurafySpacing.radiusPill),
      ),
      child: Stack(
        children: [
          // Penanda: selebar satu segmen, meluncur ke posisi aktif. Putih
          // dengan gradasi sangat tipis supaya tidak terbaca sebagai stiker
          // datar di atas track.
          AnimatedAlign(
            duration: const Duration(milliseconds: 240),
            curve: Curves.easeOutCubic,
            alignment: Alignment(alignX, 0.0),
            child: FractionallySizedBox(
              widthFactor: 1 / count,
              heightFactor: 1.0,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      colors.surface,
                      Color.alphaBlend(
                        colors.edgeSoft.withValues(alpha: 0.55),
                        colors.surface,
                      ),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(QurafySpacing.radiusPill),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(
                        alpha: isDark ? 0.24 : 0.05,
                      ),
                      blurRadius: 4.0,
                      offset: const Offset(0, 1),
                    ),
                  ],
                ),
              ),
            ),
          ),
          // Label di atas penanda.
          Positioned.fill(
            child: Row(
              children: [
                for (var i = 0; i < count; i++)
                  Expanded(
                    child: _SegmentTab(
                      label: labels[i],
                      icon: icons?[i],
                      isSelected: selectedIndex == i,
                      onTap: () => onChanged(i),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SegmentTab extends StatelessWidget {
  final String label;
  final IconData? icon;
  final bool isSelected;
  final VoidCallback onTap;

  const _SegmentTab({
    required this.label,
    required this.isSelected,
    required this.onTap,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Center(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(
                icon,
                size: 16.0,
                color: isSelected ? colors.ink : colors.muted,
              ),
              const SizedBox(width: 5.0),
            ],
            Flexible(
              child: AnimatedDefaultTextStyle(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOut,
                style: typo.label.copyWith(
                  fontSize: 13.0,
                  fontWeight: isSelected ? FontWeight.w500 : FontWeight.w400,
                  // Label aktif duduk di atas penanda terang, jadi tetap `ink`.
                  color: isSelected ? colors.ink : colors.muted,
                ),
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
