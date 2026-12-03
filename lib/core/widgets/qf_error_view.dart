import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/errors/error_category.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/widgets/buttons/qf_button.dart';

/// Tampilan galat standar untuk seluruh aplikasi.
///
/// Judul dan subjudul dipilih dari [category], bukan dari pesan mentah server,
/// jadi detail teknis (status code, body, stack) tidak pernah tampil ke
/// pengguna. Satu tombol "Coba lagi" memanggil [onRetry].
class QfErrorView extends StatelessWidget {
  final ErrorCategory category;
  final VoidCallback? onRetry;
  final EdgeInsetsGeometry padding;

  /// Subjudul khusus untuk kegagalan yang bukan soal server/aplikasi, mis.
  /// pemutaran media yang gagal. Bila kosong, subjudul diambil dari
  /// [category].
  final String? subtitle;

  const QfErrorView({
    super.key,
    required this.category,
    this.onRetry,
    this.padding = const EdgeInsets.all(QurafySpacing.space6),
    this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final l10n = context.l10n;

    final (icon, title, defaultSubtitle) = switch (category) {
      ErrorCategory.server => (
        LucideIcons.serverCrash,
        l10n.errorServerTitle,
        l10n.errorServerSubtitle,
      ),
      ErrorCategory.network => (
        LucideIcons.wifiOff,
        l10n.errorNetworkTitle,
        l10n.errorNetworkSubtitle,
      ),
      ErrorCategory.system => (
        LucideIcons.bug,
        l10n.errorSystemTitle,
        l10n.errorSystemSubtitle,
      ),
    };

    return Center(
      child: Padding(
        padding: padding,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 40, color: colors.faint),
            const SizedBox(height: QurafySpacing.space4),
            Text(
              title,
              textAlign: TextAlign.center,
              style: typography.heading.copyWith(
                color: colors.ink,
                fontSize: 17.0,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: QurafySpacing.space2),
            Text(
              subtitle ?? defaultSubtitle,
              textAlign: TextAlign.center,
              style: typography.body.copyWith(
                color: colors.muted,
                fontSize: 14.0,
                height: 1.45,
              ),
            ),
            if (onRetry != null) ...[
              const SizedBox(height: QurafySpacing.space5),
              QfButton(
                onPressed: onRetry,
                variant: QfButtonVariant.dark,
                size: QfButtonSize.md,
                icon: LucideIcons.rotateCcw,
                label: l10n.commonRetry,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
