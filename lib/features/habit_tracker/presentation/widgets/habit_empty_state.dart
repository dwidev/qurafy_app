import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/cards/qf_surface_card.dart';

/// Keadaan kosong daftar kebiasaan: satu baris kosong yang sekaligus menjadi
/// aksi tambah.
///
/// Bentuknya sengaja mengikuti baris habit sungguhan, bukan kartu ajakan
/// tersendiri: daftar yang belum terisi hanya perlu satu baris untuk mulai.
/// Sholat fardhu tetap tampil di atasnya, jadi blok ini hanya menyangkut
/// kebiasaan pribadi.
class HabitEmptyState extends StatelessWidget {
  final VoidCallback onAdd;

  const HabitEmptyState({super.key, required this.onAdd});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;

    return QfSurfaceCard(
      radius: 18.0,
      padding: EdgeInsets.zero,
      onTap: onAdd,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16.0, 16.0, 16.0, 16.0),
        child: Row(
          children: [
            Container(
              width: 32.0,
              height: 32.0,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: colors.edgeSoft,
              ),
              child: Icon(LucideIcons.plus, size: 15.0, color: colors.ink),
            ),
            const SizedBox(width: 14.0),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    context.l10n.habitEmptyTitle,
                    style: typo.body.copyWith(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w500,
                      letterSpacing: -0.2,
                      color: colors.ink,
                    ),
                  ),
                  const SizedBox(height: 4.0),
                  Text(
                    context.l10n.habitEmptySubtitle,
                    style: typo.caption.copyWith(
                      fontSize: 11.5,
                      height: 1.3,
                      color: colors.muted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
