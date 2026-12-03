import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:gal/gal.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../../core/design_system/spacing.dart';
import '../../../../../core/di/injection.dart';
import '../../../../../core/extensions/context_extension.dart';

import 'package:qurafy_app/l10n/generated/app_localizations.dart';

import '../../../../../core/widgets/qf_mini_toast.dart';
import '../../../domain/entities/share_card_data.dart';
import '../../services/share_card_image_service.dart';
import '../../share_card_labels.dart';

enum _ShareCardAction { save, share, copyText }

/// Pilihan setelah kartu selesai disusun: simpan ke Galeri, bagikan gambar
/// lewat aplikasi lain (Instagram, WhatsApp, dll), atau salin teksnya.
///
/// Dipakai kedua layar kartu bagikan supaya perilaku ekspor hanya ditulis
/// sekali.
class ShareCardActionsSheet extends StatelessWidget {
  final ShareCardData data;

  /// Batas gambar kartu yang sedang dilihat di pratinjau.
  final GlobalKey cardKey;

  const ShareCardActionsSheet({
    super.key,
    required this.data,
    required this.cardKey,
  });

  static Future<void> show(
    BuildContext context, {
    required ShareCardData data,
    required GlobalKey cardKey,
  }) async {
    final action = await showModalBottomSheet<_ShareCardAction>(
      context: context,
      backgroundColor: Colors.transparent,
      useSafeArea: true,
      builder: (_) => ShareCardActionsSheet(data: data, cardKey: cardKey),
    );
    if (action == null || !context.mounted) return;
    await _run(context, action, data, cardKey);
  }

  static Future<void> _run(
    BuildContext context,
    _ShareCardAction action,
    ShareCardData data,
    GlobalKey cardKey,
  ) async {
    final images = getIt<ShareCardImageService>();
    final l10n = context.l10n;

    try {
      switch (action) {
        case _ShareCardAction.copyText:
          await Clipboard.setData(
            ClipboardData(text: shareCardShareText(data, l10n)),
          );
          if (context.mounted) {
            _toast(
              context,
              l10n.shareCardToastCopied,
              LucideIcons.copy,
              accent: true,
            );
          }
        case _ShareCardAction.save:
          final bytes = await images.capture(cardKey);
          await images.saveToGallery(bytes, name: images.fileName(data));
          if (context.mounted) {
            _toast(
              context,
              l10n.shareCardToastSaved,
              LucideIcons.circleCheck,
              accent: true,
            );
          }
        case _ShareCardAction.share:
          final bytes = await images.capture(cardKey);
          await images.share(
            bytes,
            name: images.fileName(data),
            text: shareCardShareText(data, l10n),
          );
      }
    } on GalException catch (error) {
      if (context.mounted) {
        _toast(context, _galMessage(error.type, l10n), LucideIcons.circleAlert);
      }
    } catch (_) {
      if (context.mounted) {
        _toast(
          context,
          l10n.shareCardToastCreateFailed,
          LucideIcons.circleAlert,
        );
      }
    }
  }

  static String _galMessage(GalExceptionType type, AppLocalizations l10n) =>
      switch (type) {
        GalExceptionType.permissionDenied => l10n.shareCardGalPermissionDenied,
        GalExceptionType.notEnoughSpace => l10n.shareCardGalNotEnoughSpace,
        GalExceptionType.notSupportedFormat => l10n.shareCardGalNotSupported,
        GalExceptionType.unexpected => l10n.shareCardGalSaveFailed,
      };

  static void _toast(
    BuildContext context,
    String message,
    IconData icon, {
    bool accent = false,
  }) {
    if (!context.mounted) return;
    QfMiniToast.show(context, message, icon: icon, accent: accent);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final typography = context.typography;

    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            QurafySpacing.space4,
            QurafySpacing.space3,
            QurafySpacing.space4,
            QurafySpacing.space4,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: colors.edgeSoft,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: QurafySpacing.space4),
              Text(
                l10n.shareCardActionsTitle,
                style: typography.heading.copyWith(
                  fontWeight: FontWeight.bold,
                  color: colors.ink,
                  fontSize: 16.0,
                ),
              ),
              const SizedBox(height: QurafySpacing.space1),
              Text(
                l10n.shareCardActionsBody,
                style: typography.body.copyWith(
                  color: colors.muted,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: QurafySpacing.space3),
              _ActionRow(
                icon: LucideIcons.download,
                label: l10n.shareCardActionSave,
                onTap: () => Navigator.of(context).pop(_ShareCardAction.save),
              ),
              _ActionRow(
                icon: LucideIcons.share2,
                label: l10n.shareCardActionShareImage,
                onTap: () => Navigator.of(context).pop(_ShareCardAction.share),
              ),
              _ActionRow(
                icon: LucideIcons.copy,
                label: l10n.shareCardActionCopyText,
                onTap: () =>
                    Navigator.of(context).pop(_ShareCardAction.copyText),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ActionRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _ActionRow({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12.0),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: QurafySpacing.space2,
          vertical: QurafySpacing.space3,
        ),
        child: Row(
          children: [
            Icon(icon, size: 18.0, color: colors.ink),
            const SizedBox(width: QurafySpacing.space3),
            Text(label, style: typography.body.copyWith(color: colors.ink)),
          ],
        ),
      ),
    );
  }
}
