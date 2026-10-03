import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../cubit/entitlement_cubit.dart';

class SubscriptionPlanCard extends StatelessWidget {
  final bool isAnnual;

  const SubscriptionPlanCard({super.key, required this.isAnnual});

  static const features = <(String, String?)>[
    ('Seluruh akses paket Free', 'Termasuk 30 Juz & audio qari'),
    ('Jeda & Smart Recovery tanpa batas', 'Sesuaikan jadwal tanpa kuota'),
    ('Analitik tilawah mendalam', 'Grafik mingguan, bulanan & tahunan'),
    ('Pengingat cerdas tilawah', 'Otomatis saat weekend & tertinggal'),
    ('Kustom jam notifikasi', 'Fleksibel sesuai waktu luangmu'),
    ('Ekspor riwayat ke CSV', 'Simpan & bagikan pencapaian'),
  ];

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;

    final price = isAnnual ? 'Rp199.000' : 'Rp29.000';
    final originalPrice = isAnnual ? 'Rp348.000' : 'Rp49.000';
    final savings = isAnnual ? 'HEMAT 43%' : 'HEMAT 41%';
    final period = isAnnual ? 'tahun' : 'bulan';
    final planSubtitle = isAnnual
        ? 'Paling hemat untuk istiqomah'
        : 'Fleksibel, berhenti kapan saja';
    final buttonLabel = isAnnual
        ? 'Mulai Uji Coba 7 Hari'
        : 'Aktifkan Pro Bulanan';

    // Tahunan = Dark Slate Card ala QuickReadingCard di Home
    // Bulanan = Clean Surface Card dengan aksen hijau Qurafy
    if (isAnnual) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 22.0, vertical: 26.0),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22.0),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF26292E), Color(0xFF141517)],
          ),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.12),
            width: 1.0,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.20),
              blurRadius: 18,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            'Qurafy Pro',
                            style: typo.heading.copyWith(
                              fontSize: 17.0,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                              letterSpacing: -0.3,
                            ),
                          ),
                          const SizedBox(width: 6.0),
                          Icon(
                            LucideIcons.crown,
                            size: 14.0,
                            color: colors.accent,
                          ),
                        ],
                      ),
                      const SizedBox(height: 2.0),
                      Text(
                        planSubtitle,
                        style: typo.caption.copyWith(
                          fontSize: 12.0,
                          color: const Color(0xFF9CA3AF),
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10.0,
                    vertical: 4.0,
                  ),
                  decoration: BoxDecoration(
                    color: colors.accent.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(
                      QurafySpacing.radiusPill,
                    ),
                    border: Border.all(
                      color: colors.accent.withValues(alpha: 0.40),
                      width: 1.0,
                    ),
                  ),
                  child: Text(
                    savings,
                    style: typo.label.copyWith(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: colors.accent,
                      letterSpacing: 0.3,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18.0),
            // Price
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  price,
                  style: typo.heading.copyWith(
                    fontSize: 30.0,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    letterSpacing: -0.6,
                  ),
                ),
                const SizedBox(width: 6.0),
                Text(
                  '/ $period',
                  style: typo.body.copyWith(
                    fontSize: 13.5,
                    color: const Color(0xFF9CA3AF),
                  ),
                ),
                const SizedBox(width: 8.0),
                Text(
                  originalPrice,
                  style: typo.caption.copyWith(
                    fontSize: 12.5,
                    color: const Color(0xFF6B7280),
                    decoration: TextDecoration.lineThrough,
                    decorationColor: const Color(0xFF6B7280),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4.0),
            Text(
              'Setara Rp16.583 / bulan',
              style: typo.caption.copyWith(
                fontSize: 12.0,
                color: const Color(0xFF9CA3AF),
              ),
            ),
            const SizedBox(height: 14.0),
            Divider(color: Colors.white.withValues(alpha: 0.10), height: 1.0),
            const SizedBox(height: 14.0),
            // Clean Feature List
            for (final (title, subtitle) in features)
              Padding(
                padding: const EdgeInsets.only(bottom: 10.0),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 2.5),
                      child: Icon(
                        LucideIcons.check,
                        size: 14.0,
                        color: colors.accent,
                      ),
                    ),
                    const SizedBox(width: 10.0),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: typo.body.copyWith(
                              fontSize: 13.0,
                              fontWeight: FontWeight.w500,
                              color: Colors.white,
                              height: 1.25,
                            ),
                          ),
                          if (subtitle != null) ...[
                            const SizedBox(height: 1.5),
                            Text(
                              subtitle,
                              style: typo.caption.copyWith(
                                fontSize: 11.0,
                                color: const Color(0xFF9CA3AF),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 14.0),
            // CTA Button Accent
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: colors.accent,
                foregroundColor: colors.onAccent,
                elevation: 0,
                minimumSize: const Size.fromHeight(46.0),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14.0),
                ),
                shadowColor: Colors.transparent,
              ),
              onPressed: () => _onSubscribeTap(context),
              child: Text(
                buttonLabel,
                style: typo.body.copyWith(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: colors.onAccent,
                ),
              ),
            ),
          ],
        ),
      );
    }

    // Bulanan = Clean Surface Card
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 22.0, vertical: 26.0),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(22.0),
        border: Border.all(
          color: colors.ink.withValues(alpha: 0.15),
          width: 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 14,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Qurafy Pro',
                      style: typo.heading.copyWith(
                        fontSize: 17.0,
                        fontWeight: FontWeight.w700,
                        color: colors.ink,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 2.0),
                    Text(
                      planSubtitle,
                      style: typo.caption.copyWith(
                        fontSize: 12.0,
                        color: colors.muted,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10.0,
                  vertical: 4.0,
                ),
                decoration: BoxDecoration(
                  color: colors.edgeSoft,
                  borderRadius: BorderRadius.circular(QurafySpacing.radiusPill),
                ),
                child: Text(
                  savings,
                  style: typo.label.copyWith(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: colors.ink,
                    letterSpacing: 0.3,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18.0),
          // Price
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                price,
                style: typo.heading.copyWith(
                  fontSize: 30.0,
                  fontWeight: FontWeight.w800,
                  color: colors.ink,
                  letterSpacing: -0.6,
                ),
              ),
              const SizedBox(width: 6.0),
              Text(
                '/ $period',
                style: typo.body.copyWith(fontSize: 13.5, color: colors.muted),
              ),
              const SizedBox(width: 8.0),
              Text(
                originalPrice,
                style: typo.caption.copyWith(
                  fontSize: 12.5,
                  color: colors.faint,
                  decoration: TextDecoration.lineThrough,
                  decorationColor: colors.faint,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16.0),
          Divider(color: colors.edgeSoft, height: 1.0),
          const SizedBox(height: 14.0),
          // Clean Feature List
          for (final (title, subtitle) in features)
            Padding(
              padding: const EdgeInsets.only(bottom: 10.0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 2.5),
                    child: Icon(
                      LucideIcons.check,
                      size: 14.0,
                      color: colors.ink,
                    ),
                  ),
                  const SizedBox(width: 10.0),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: typo.body.copyWith(
                            fontSize: 13.0,
                            fontWeight: FontWeight.w500,
                            color: colors.body,
                            height: 1.25,
                          ),
                        ),
                        if (subtitle != null) ...[
                          const SizedBox(height: 1.5),
                          Text(
                            subtitle,
                            style: typo.caption.copyWith(
                              fontSize: 11.0,
                              color: colors.faint,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 14.0),
          // CTA Button Ink
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: colors.ink,
              foregroundColor: colors.paper,
              elevation: 0,
              minimumSize: const Size.fromHeight(46.0),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14.0),
              ),
              shadowColor: Colors.transparent,
            ),
            onPressed: () => _onSubscribeTap(context),
            child: Text(
              buttonLabel,
              style: typo.body.copyWith(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: colors.paper,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _onSubscribeTap(BuildContext context) {
    final cubit = context.read<EntitlementCubit>();
    cubit.refresh();
    final typo = context.typography;
    final colors = context.colors;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Pembelian akan segera tersedia. Status diperbarui.',
          style: typo.body.copyWith(color: colors.ink),
        ),
        backgroundColor: colors.surface,
      ),
    );
  }
}
