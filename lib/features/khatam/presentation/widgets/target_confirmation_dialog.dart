import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/buttons/qf_button.dart';

/// Dialog konfirmasi target bacaan sebelum sesi mushaf dimulai.
///
/// Dipakai bersama oleh sesi personal dan Khatam Bareng supaya salinannya sama.
/// Tombol mulai ditahan selama [isPageReady] masih `false`, agar sesi tidak
/// berjalan di atas halaman mushaf yang belum selesai dimuat.
class TargetConfirmationDialog {
  const TargetConfirmationDialog._();

  static Future<bool?> show(
    BuildContext context, {
    required String? planTitle,
    required String? targetTitle,
    required int activePage,
    required ValueListenable<bool> isPageReady,
  }) {
    return showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        final colors = dialogContext.colors;
        final typography = dialogContext.typography;
        final l10n = dialogContext.l10n;

        return PopScope(
          canPop: false,
          child: AlertDialog(
            backgroundColor: colors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: BorderSide(color: colors.edgeSoft, width: 1.0),
            ),
            titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
            contentPadding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
            actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            title: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: colors.accentSoft,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    LucideIcons.bookOpenCheck,
                    size: 20,
                    color: colors.accent,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    l10n.khatamTargetConfirmTitle,
                    style: typography.heading.copyWith(
                      fontSize: 16.0,
                      fontWeight: FontWeight.w600,
                      color: colors.ink,
                    ),
                  ),
                ),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  planTitle ?? l10n.khatamDefaultPlanTitle,
                  style: typography.caption.copyWith(
                    color: colors.muted,
                    fontSize: 12.0,
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12.0,
                    vertical: 10.0,
                  ),
                  decoration: BoxDecoration(
                    color: colors.paper,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: colors.edgeSoft, width: 1.0),
                  ),
                  child: Row(
                    children: [
                      Icon(LucideIcons.flag, size: 16, color: colors.accent),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          targetTitle ?? l10n.khatamPageNumber(activePage),
                          style: typography.body.copyWith(
                            fontSize: 14.0,
                            fontWeight: FontWeight.w600,
                            color: colors.ink,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  l10n.khatamTargetConfirmTimerNote,
                  style: typography.caption.copyWith(
                    color: colors.muted,
                    fontSize: 12.0,
                    height: 1.4,
                  ),
                ),
              ],
            ),
            actions: [
              Row(
                children: [
                  Expanded(
                    child: ValueListenableBuilder<bool>(
                      valueListenable: isPageReady,
                      builder: (context, isReady, _) => QfButton(
                        label: isReady
                            ? l10n.homeStartReading
                            : l10n.khatamPreparingPage,
                        variant: QfButtonVariant.dark,
                        size: QfButtonSize.md,
                        expand: true,
                        onPressed: isReady
                            ? () => Navigator.of(dialogContext).pop(true)
                            : null,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
