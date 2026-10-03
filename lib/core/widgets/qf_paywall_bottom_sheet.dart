import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../design_system/spacing.dart';
import '../extensions/context_extension.dart';
import '../router/app_router.dart';

/// Bottom sheet penawaran Qurafy Pro.
///
/// Design Read: in-app paywall for Quran habit app, calm editorial minimal,
/// dial ENERGY 1 / RHYTHM 1 / MOTION 1. Flat white, no gradient, no glass,
/// no glow. One accent (green) only on CTA and "Pro" wordmark.
///
/// Reasons (R-31):
/// - color surface+edgeSoft only: keep Quran reading context calm, green
///   only on action so CTA is focal point.
/// - left-aligned editorial header: Qurafy uses Lora for "Qurafy" wordmark,
///   edit not center template.
/// - benefit list as bordered list with dividers not cards: 3 benefits equal
///   weight do not need mosaic, list is honest.
/// - icons muted not green: avoid accent everywhere, relevance is enough
///   (chartLine=analytics, infinity=recovery loop, share2=share).
/// - radii 24/16/12 from spacing scale: modal>list>button hierarchy, not
///   default pill everywhere.
/// - copy Indonesian plain, no buzzwords/em dash, MR-21 no loss threat.
class QfPaywallBottomSheet extends StatelessWidget {
  const QfPaywallBottomSheet({super.key});

  static Future<void> show({required BuildContext context}) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const QfPaywallBottomSheet(),
    );
  }

  void _openPlans(BuildContext context) {
    final router = GoRouter.of(context);
    Navigator.of(context).pop();
    router.push(AppRouter.subscriptionPlansPath);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;

    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24.0)),
        border: Border.all(color: colors.edge, width: 1.0),
      ),
      padding: const EdgeInsets.fromLTRB(
        QurafySpacing.space6,
        QurafySpacing.space3,
        QurafySpacing.space6,
        QurafySpacing.space6,
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 32.0,
                  height: 4.0,
                  decoration: BoxDecoration(
                    color: colors.edge,
                    borderRadius: BorderRadius.circular(2.0),
                  ),
                ),
              ),
              const SizedBox(height: QurafySpacing.space6),
              Row(
                children: [
                  Text(
                    'Qurafy',
                    style: typo.fontVoice.copyWith(
                      fontSize: 14.0,
                      fontWeight: FontWeight.w600,
                      color: colors.ink,
                    ),
                  ),
                  const SizedBox(width: 4.0),
                  Text(
                    'PRO',
                    style: typo.caption.copyWith(
                      fontSize: 10.0,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.8,
                      color: colors.accent,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: QurafySpacing.space3),
              Text(
                'Jadwal berubah, khatam tetap jalan',
                style: typo.heading.copyWith(
                  fontSize: 20.0,
                  fontWeight: FontWeight.w700,
                  color: colors.ink,
                  height: 1.25,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: QurafySpacing.space2),
              Text(
                'Fitur ini bagian dari Qurafy Pro. Bacaan Al-Quran dan rencana khatam aktif tetap bisa dipakai seperti biasa.',
                style: typo.body.copyWith(
                  fontSize: 13.0,
                  color: colors.muted,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: QurafySpacing.space6),
              Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16.0),
                  border: Border.all(color: colors.edgeSoft, width: 1.0),
                ),
                child: Column(
                  children: [
                    _BenefitRow(
                      icon: LucideIcons.chartColumn,
                      title: 'Statistik perjalanan lengkap',
                      subtitle: 'Mingguan, bulanan, dan tahunan',
                    ),
                    Divider(height: 1.0, color: colors.edgeSoft),
                    _BenefitRow(
                      icon: LucideIcons.refreshCw,
                      title: 'Jeda dan pemulihan tanpa batas',
                      subtitle: 'Atur ulang jadwal saat hidup mengganggu',
                    ),
                    Divider(height: 1.0, color: colors.edgeSoft),
                    _BenefitRow(
                      icon: LucideIcons.share2,
                      title: 'Arsip yang bisa diekspor dan dibagikan',
                      subtitle: 'Simpan CSV dan bagikan pencapaian',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: QurafySpacing.space6),
              SizedBox(
                width: double.infinity,
                height: 48.0,
                child: FilledButton(
                  onPressed: () => _openPlans(context),
                  style: FilledButton.styleFrom(
                    backgroundColor: colors.accent,
                    foregroundColor: colors.onAccent,
                    elevation: 0.0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12.0),
                    ),
                  ),
                  child: Text(
                    'Lihat Paket Pro',
                    style: typo.label.copyWith(
                      fontSize: 14.0,
                      fontWeight: FontWeight.w700,
                      color: colors.onAccent,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: QurafySpacing.space2),
              Center(
                child: TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  style: TextButton.styleFrom(
                    foregroundColor: colors.muted,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16.0,
                      vertical: 10.0,
                    ),
                    minimumSize: const Size(44.0, 44.0),
                  ),
                  child: Text(
                    'Nanti saja',
                    style: typo.label.copyWith(
                      fontSize: 13.0,
                      fontWeight: FontWeight.w500,
                      color: colors.muted,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: QurafySpacing.space1),
              Center(
                child: Text(
                  'Teks mushaf, terjemahan, dan audio qari tetap gratis',
                  textAlign: TextAlign.center,
                  style: typo.caption.copyWith(
                    fontSize: 11.0,
                    color: colors.muted,
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BenefitRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const _BenefitRow({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: QurafySpacing.space4,
        vertical: 14.0,
      ),
      child: Row(
        children: [
          Icon(icon, size: 18.0, color: colors.muted),
          const SizedBox(width: QurafySpacing.space3),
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
                const SizedBox(height: 2.0),
                Text(
                  subtitle,
                  style: typo.caption.copyWith(
                    fontSize: 12.0,
                    color: colors.muted,
                    height: 1.3,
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
