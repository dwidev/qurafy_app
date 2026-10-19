import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/widgets/qf_pro_badge.dart';

import 'home_card.dart';

/// Pintasan menuju halaman Statistik & Analisis.
///
/// Kartu inilah **massa gelap** dashboard. Latarnya gradasi `planSurface` yang
/// sama dengan kartu target Khatam di tempat lain, jadi Statistik terbaca
/// sebagai bidang data dengan bobot sendiri — bukan satu baris putih biasa.
///
/// Kartu Khatam dan Kalender Journey tetap terang: satu massa gelap per layar
/// (`docs/design-system.md` §9.5), dan di sini pilihannya jatuh ke Statistik.
class HomeAnalyticsTile extends StatelessWidget {
  final VoidCallback? onTap;

  /// Tampilkan badge "PRO" untuk pengguna di paket gratis (free plan).
  final bool showProBadge;

  const HomeAnalyticsTile({super.key, this.onTap, this.showProBadge = false});

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;
    final isDark = context.theme.brightness == Brightness.dark;

    // Dark mode: surface app sudah gelap (#171717), jadi kartu dinaikkan sedikit
    // agar tetap terbaca sebagai bidang tersendiri — bukan gradasi pekat yang
    // justru tenggelam ke latar.
    final gradientStart = isDark
        ? const Color(0xFF2A2F36)
        : const Color(0xFF272C32);
    final gradientEnd = isDark
        ? const Color(0xFF1C2024)
        : const Color(0xFF1A1E23);

    final card = HomeCard(
      onTap: onTap,
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [gradientStart, gradientEnd],
      ),
      border: Border.all(
        color: Colors.white.withValues(alpha: isDark ? 0.16 : 0.12),
        width: 1,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.12),
                width: 1,
              ),
            ),
            child: Icon(
              LucideIcons.barChart2,
              size: 16,
              color: Colors.white.withValues(alpha: 0.90),
            ),
          ),
          const SizedBox(width: QurafySpacing.space3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Statistik & Analisis Bacaan',
                  style: typography.body.copyWith(
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                    fontSize: 13.5,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 1),
                Text(
                  'Pantau ritme tilawah & konsistensi',
                  style: typography.caption.copyWith(
                    color: Colors.white.withValues(alpha: 0.70),
                    fontSize: 11.5,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: QurafySpacing.space2),
          Icon(
            LucideIcons.chevronRight,
            size: 16,
            color: Colors.white.withValues(alpha: 0.45),
          ),
        ],
      ),
    );

    if (!showProBadge) return card;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        card,
        const Positioned(
          top: -8.0,
          right: 14.0,
          child: IgnorePointer(child: QfProBadge(size: 9.0)),
        ),
      ],
    );
  }
}
