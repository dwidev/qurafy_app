import 'package:flutter/material.dart';

import 'package:qurafy_app/core/design_system/spacing.dart';

import 'package:qurafy_app/core/extensions/context_extension.dart';

/// Baris pengaturan standar: judul/subjudul di kiri, kontrol di kanan.
///
/// Gaya "iOS Settings modern": tinggi baris lega, judul tegas, subjudul ringkas
/// satu baris. Sengaja tanpa ikon atau penanda dekoratif — satu-satunya warna di
/// baris adalah kontrolnya.
class QfSettingsTile extends StatelessWidget {
  static const double horizontalPadding = QurafySpacing.space4 + 2;

  final String title;

  /// Subjudul opsional. Bila kosong, baris menjadi satu baris yang lebih ringkas.
  final String subtitle;

  final Widget trailing;
  final VoidCallback? onTap;

  const QfSettingsTile({
    super.key,
    required this.title,
    this.subtitle = '',
    required this.trailing,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    final hasSub = subtitle.trim().isNotEmpty;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: horizontalPadding,
          vertical: QurafySpacing.space3 + 3,
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: typography.body.copyWith(
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                      color: colors.ink,
                    ),
                  ),
                  if (hasSub) ...[
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: typography.caption.copyWith(
                        color: colors.muted,
                        fontSize: 12.5,
                        height: 1.3,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: QurafySpacing.space3),
            trailing,
          ],
        ),
      ),
    );
  }
}
