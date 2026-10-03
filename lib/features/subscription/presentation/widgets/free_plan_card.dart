import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/extensions/context_extension.dart';

/// Kartu paket Free di katalog langganan.
///
/// Tragedi lama: dark card tahunan vs surface bulanan vs Free — tiga visual
/// personality berbeda. Sekarang: satu surface, beda hanya di CTA.
/// Free: tombol abu non-interaktif (paket aktif), tidak menyaingi CTA hijau.
class FreePlanCard extends StatelessWidget {
  const FreePlanCard({super.key});

  static const features = <(String, String?)>[
    ('Khatam Al-Qur\'an tanpa batas', 'Akses seluruh 30 Juz & 114 Surah'),
    ('1 Rencana Khatam aktif', 'Target tilawah harian terstruktur'),
    ('Smart Recovery standar', 'Maksimal 2x penyesuaian per rencana'),
    ('Mode Jeda bacaan', 'Maksimal 3 hari (2x per rencana)'),
    ('Pengingat harian tilawah', 'Waktu pengingat standar'),
    ('Riwayat & arsip tilawah', 'Catatan capaian khatam tersimpan'),
  ];

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 22.0, vertical: 26.0),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(20.0),
        border: Border.all(color: colors.edge, width: 1.0),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header: wordmark editorial + label gratis teks biasa
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          'Qurafy',
                          style: typo.fontVoice.copyWith(
                            fontSize: 16.0,
                            fontWeight: FontWeight.w600,
                            color: colors.ink,
                          ),
                        ),
                        const SizedBox(width: 4.0),
                        Text(
                          'FREE',
                          style: typo.caption.copyWith(
                            fontSize: 10.0,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.8,
                            color: colors.muted,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2.0),
                    Text(
                      'Akses dasar ibadah harian',
                      style: typo.caption.copyWith(
                        fontSize: 12.0,
                        color: colors.muted,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                'Gratis',
                style: typo.label.copyWith(
                  fontSize: 11.0,
                  fontWeight: FontWeight.w600,
                  color: colors.muted,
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
                'Rp0',
                style: typo.heading.copyWith(
                  fontSize: 30.0,
                  fontWeight: FontWeight.w800,
                  color: colors.ink,
                  letterSpacing: -0.6,
                ),
              ),
              const SizedBox(width: 6.0),
              Text(
                '/ selamanya',
                style: typo.body.copyWith(fontSize: 13.5, color: colors.muted),
              ),
            ],
          ),
          const SizedBox(height: 14.0),
          Divider(color: colors.edgeSoft, height: 1.0),
          const SizedBox(height: 14.0),
          // Feature list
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
                      color: colors.muted,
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
          // Status abu: paket aktif, bukan CTA.
          Container(
            height: 48.0,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: colors.edgeSoft,
              borderRadius: BorderRadius.circular(12.0),
            ),
            child: Text(
              'Paket Aktif Saat Ini',
              style: typo.label.copyWith(
                fontSize: 14.0,
                fontWeight: FontWeight.w600,
                color: colors.muted,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
