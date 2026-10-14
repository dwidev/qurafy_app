import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/extensions/context_extension.dart';
import 'home_card.dart';

/// Kartu ajakan untuk pengguna yang **sudah ikut Khatam Bareng tetapi belum
/// punya plan personal**.
///
/// Tanpa kartu ini, kondisi "grup saja" akan tampak seperti dashboard yang
/// rusak: separuh isi hilang tanpa penjelasan. Kartu ini menutup celah itu dan
/// menyebut tindakan yang jelas — buat plan personal sendiri.
/// Tanpa kotak ikon. Dulu ada `bookPlus` di kotak `accentSoft`, yang bersamaan
/// dengan kartu-kartu lain membuat seluruh dashboard berupa siluet yang sama
/// ("kotak ikon, dua baris teks, chevron") — persis yang dimaksud R-14. Ajakan
/// ini bicara lewat kalimatnya; ikonnya tidak menambah apa pun.
class PersonalPlanInviteCard extends StatelessWidget {
  final VoidCallback? onCreatePlan;

  const PersonalPlanInviteCard({super.key, this.onCreatePlan});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return HomeCard(
      onTap: onCreatePlan,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Belum ada plan personal',
                  style: typography.body.copyWith(
                    color: colors.ink,
                    fontWeight: FontWeight.w700,
                    fontSize: 14.0,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Susun jadwal bacaanmu sendiri, terpisah dari grup.',
                  style: typography.caption.copyWith(
                    color: colors.muted,
                    fontSize: 11.5,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Icon(LucideIcons.chevronRight, size: 16, color: colors.muted),
        ],
      ),
    );
  }
}
