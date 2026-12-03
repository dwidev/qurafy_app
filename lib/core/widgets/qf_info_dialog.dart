import 'package:flutter/material.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';

/// Satu blok isi pada [QfInfoDialog]: [heading] opsional di atas [body].
class QfInfoSection {
  final String? heading;
  final String body;

  const QfInfoSection(this.body, {this.heading});
}

/// Dialog informasi reusable — judul (dengan ikon opsional) + deret blok teks
/// (heading + body) + tombol tutup.
///
/// Dipakai untuk menjelaskan fitur tanpa aksi (mis. "Bagian terbuka" pada papan
/// giliran). Bila perlu konfirmasi ya/tidak, gunakan [QfNativeConfirmDialog].
class QfInfoDialog {
  QfInfoDialog._();

  static Future<void> show({
    required BuildContext context,
    required String title,
    IconData? icon,
    required List<QfInfoSection> sections,
    String? closeLabel,
  }) {
    return showDialog<void>(
      context: context,
      builder: (dialogContext) {
        final dialogColors = dialogContext.colors;
        final dialogTypography = dialogContext.typography;

        return AlertDialog(
          backgroundColor: dialogColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Row(
            children: [
              if (icon != null) ...[
                Icon(icon, size: 20.0, color: dialogColors.accent),
                const SizedBox(width: 8.0),
              ],
              Expanded(
                child: Text(
                  title,
                  style: dialogTypography.heading.copyWith(
                    color: dialogColors.ink,
                    fontSize: 16.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var i = 0; i < sections.length; i++) ...[
                if (i > 0) const SizedBox(height: 12.0),
                if (sections[i].heading != null) ...[
                  Text(
                    sections[i].heading!,
                    style: dialogTypography.body.copyWith(
                      color: dialogColors.ink,
                      fontWeight: FontWeight.w600,
                      fontSize: 13.5,
                    ),
                  ),
                  const SizedBox(height: 4.0),
                ],
                Text(
                  sections[i].body,
                  style: dialogTypography.body.copyWith(
                    color: dialogColors.muted,
                    fontSize: 14.0,
                    height: 1.45,
                  ),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(
                closeLabel ?? dialogContext.l10n.commonClose,
                style: dialogTypography.label.copyWith(
                  color: dialogColors.ink,
                  fontWeight: FontWeight.w600,
                  fontSize: 14.0,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
