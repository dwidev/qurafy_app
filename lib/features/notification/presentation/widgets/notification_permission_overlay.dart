import 'package:flutter/material.dart';

import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/widgets/buttons/qf_button.dart';
import 'package:qurafy_app/core/widgets/overlays/qf_blur_overlay.dart';

/// Overlay standar (blur penuh tanpa card) untuk meminta izin notifikasi saat
/// halaman pengaturan notifikasi dibuka.
///
/// Pengguna boleh memilih `Nanti`: halaman tetap terbuka dan preferensi tidak
/// berubah. Tanpa izin, push tidak muncul tetapi daftar notifikasi in-app
/// tetap berjalan.
class NotificationPermissionOverlay extends StatelessWidget {
  final bool permanentlyDenied;

  /// Dipanggil saat pengguna menekan aksi utama (Izinkan / Buka Pengaturan).
  final Future<void> Function() onAllow;
  final VoidCallback onLater;

  const NotificationPermissionOverlay({
    super.key,
    required this.permanentlyDenied,
    required this.onAllow,
    required this.onLater,
  });

  /// Menampilkan overlay non-dismissible. `true` bila pengguna memilih aksi
  /// utama.
  static Future<bool> show(
    BuildContext context, {
    required bool permanentlyDenied,
    required Future<void> Function() onAllow,
  }) async {
    final result = await QfBlurOverlay.show<bool>(
      context,
      semanticsLabel: context.l10n.notifPermissionOverlayTitle,
      child: NotificationPermissionOverlay(
        permanentlyDenied: permanentlyDenied,
        onAllow: onAllow,
        onLater: () => Navigator.of(context).pop(false),
      ),
    );
    if (result == true) await onAllow();
    return result == true;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final typography = context.typography;

    return PopScope(
      canPop: false,
      child: SafeArea(
        child: Padding(
          padding: QurafySpacing.all5,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ExcludeSemantics(
                    child: Icon(
                      Icons.notifications_off_outlined,
                      size: 40.0,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: QurafySpacing.space4),
                  Semantics(
                    header: true,
                    child: Text(
                      l10n.notifPermissionOverlayTitle,
                      textAlign: TextAlign.center,
                      style: typography.heading.copyWith(color: Colors.white),
                    ),
                  ),
                  const SizedBox(height: QurafySpacing.space3),
                  Text(
                    permanentlyDenied
                        ? l10n.notifPermissionDialogPermanentBody
                        : l10n.notifPermissionOverlayBody,
                    textAlign: TextAlign.center,
                    style: typography.body.copyWith(
                      color: Colors.white.withValues(alpha: 0.78),
                    ),
                  ),
                  const SizedBox(height: QurafySpacing.space4),
                  QfButton(
                    key: const ValueKey('notification_permission_allow'),
                    label: permanentlyDenied
                        ? l10n.notifPermissionDialogOpenSettings
                        : l10n.notifPermissionDialogAllow,
                    onPressed: () => Navigator.of(context).pop(true),
                    variant: QfButtonVariant.light,
                    size: QfButtonSize.lg,
                    expand: true,
                  ),
                  const SizedBox(height: QurafySpacing.space2),
                  TextButton(
                    key: const ValueKey('notification_permission_later'),
                    onPressed: onLater,
                    style: TextButton.styleFrom(
                      minimumSize: const Size(44.0, 44.0),
                      foregroundColor: Colors.white,
                      textStyle: const TextStyle(
                        decoration: TextDecoration.none,
                      ),
                    ),
                    child: Text(l10n.notifPermissionDialogLater),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
