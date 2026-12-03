import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/buttons/qf_button.dart';

/// Blok gagal memuat di dalam kartu Home, lengkap dengan tombol coba lagi.
///
/// Sengaja bukan kerangka: kerangka yang berputar terus menyiratkan "masih
/// memuat" padahal permintaan sudah selesai dan gagal.
class HomeCardError extends StatelessWidget {
  final String message;
  final VoidCallback? onRetry;

  const HomeCardError({super.key, required this.message, this.onRetry});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(LucideIcons.alertCircle, size: 15.0, color: colors.muted),
            const SizedBox(width: 6.0),
            Text(
              context.l10n.commonLoadFailed,
              style: typography.caption.copyWith(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: colors.ink,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4.0),
        Text(
          message,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: typography.caption.copyWith(
            fontSize: 11.5,
            height: 1.4,
            color: colors.muted,
          ),
        ),
        const SizedBox(height: 10.0),
        Align(
          alignment: Alignment.centerRight,
          child: QfButton(
            icon: LucideIcons.refreshCw,
            label: context.l10n.commonRetry,
            size: QfButtonSize.sm,
            pill: true,
            onPressed: onRetry,
          ),
        ),
      ],
    );
  }
}
