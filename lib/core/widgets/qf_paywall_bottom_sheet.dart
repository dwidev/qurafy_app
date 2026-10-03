import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../extensions/context_extension.dart';
import '../router/app_router.dart';
import 'qf_pro_badge.dart';

/// Bottom sheet penawaran Qurafy Pro.
///
/// Dipakai sebagai respons kontekstual saat fitur Pro diketuk pengguna Free
/// dan sebagai tujuan error interceptor 422 Pro sentinels.
///
/// Batasan (AGENTS.md §3 & MR-21):
/// - Palet putih–hitam–hijau saja, tanpa warna baru.
/// - Tidak ada copy yang menakut-nakuti pengguna dengan kehilangan data.
class QfPaywallBottomSheet extends StatelessWidget {
  /// Nama fitur yang sedang dibuka, mis. "Analytics Riwayat".
  final String? featureName;

  /// Penjelasan singkat kenapa fitur itu Pro.
  final String? description;

  const QfPaywallBottomSheet({super.key, this.featureName, this.description});

  static Future<void> show({
    required BuildContext context,
    String? featureName,
    String? description,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => QfPaywallBottomSheet(
        featureName: featureName,
        description: description,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;

    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        border: Border.all(color: colors.edgeSoft, width: 1.0),
      ),
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: colors.edge,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                const QfProBadge(size: 12),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    featureName ?? 'Fitur Qurafy Pro',
                    style: typo.heading.copyWith(
                      fontSize: 18.0,
                      color: colors.ink,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              description ??
                  'Fitur ini merupakan bagian dari Qurafy Pro. '
                      'Semua bacaan Al-Qur\'an dan rencana khatam aktifmu tetap '
                      'bisa dipakai seperti biasa.',
              style: typo.body.copyWith(fontSize: 14.0, color: colors.body),
            ),
            const SizedBox(height: 24),
            _ProBenefitRow(
              icon: LucideIcons.chartLine,
              title: 'Analytics & rekap perjalanan',
              subtitle: 'Statistik mingguan, bulanan, dan tahunan.',
            ),
            const SizedBox(height: 12),
            _ProBenefitRow(
              icon: LucideIcons.infinity,
              title: 'Jeda & Smart Recovery tanpa kuota',
              subtitle: 'Lebih fleksibel saat jadwal berubah.',
            ),
            const SizedBox(height: 12),
            _ProBenefitRow(
              icon: LucideIcons.share2,
              title: 'Ekspor & bagikan arsip khatam',
              subtitle: 'Simpan dan bagikan pencapaianmu.',
            ),
            const SizedBox(height: 28),
            FilledButton(
              onPressed: () {
                // Router diambil sebelum pop: setelah sheet tertutup, context
                // modal sudah tidak aktif untuk navigasi.
                final router = GoRouter.of(context);
                Navigator.of(context).pop();
                router.push(AppRouter.subscriptionPlansPath);
              },
              style: FilledButton.styleFrom(
                backgroundColor: colors.accent,
                foregroundColor: colors.onAccent,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(
                'Lihat Paket Pro',
                style: typo.label.copyWith(
                  fontSize: 14.0,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(
                'Nanti saja',
                style: typo.label.copyWith(fontSize: 13.0, color: colors.muted),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProBenefitRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const _ProBenefitRow({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20.0, color: colors.accent),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: typo.label.copyWith(
                  fontSize: 13.0,
                  fontWeight: FontWeight.w600,
                  color: colors.ink,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: typo.caption.copyWith(
                  fontSize: 12.0,
                  color: colors.muted,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
