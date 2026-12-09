import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/widgets/buttons/qf_button.dart';

/// Overlay penuh (tanpa kartu) untuk meminta izin notifikasi dari halaman
/// pengaturan: latar blur + scrim gelap, konten langsung di atasnya.
///
/// Pengguna boleh melewati (`Nanti`), jadi overlay tidak memaksa; informasi
/// pentingnya adalah: tanpa izin, notifikasi tidak tampil sebagai push, tetapi
/// tetap masuk daftar notifikasi di aplikasi.
class NotificationPermissionOverlay extends StatelessWidget {
  final VoidCallback onAllow;
  final VoidCallback onLater;

  const NotificationPermissionOverlay({
    super.key,
    required this.onAllow,
    required this.onLater,
  });

  /// Menampilkan overlay non-dismissible; `true` bila pengguna memilih
  /// mengizinkan.
  static Future<bool> show(
    BuildContext context, {
    required Future<void> Function() onAllow,
  }) async {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final result = await showGeneralDialog<bool>(
      context: context,
      useRootNavigator: true,
      barrierDismissible: false,
      barrierLabel: '',
      barrierColor: Colors.black.withValues(alpha: 0.78),
      transitionDuration: reduceMotion
          ? Duration.zero
          : const Duration(milliseconds: 180),
      pageBuilder: (dialogContext, _, _) => Material(
        type: MaterialType.transparency,
        child: NotificationPermissionOverlay(
          onAllow: () => Navigator.of(dialogContext).pop(true),
          onLater: () => Navigator.of(dialogContext).pop(false),
        ),
      ),
      transitionBuilder: (dialogContext, animation, _, child) {
        if (MediaQuery.disableAnimationsOf(dialogContext)) return child;
        final curve = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );
        return BackdropFilter(
          filter: ImageFilter.blur(
            sigmaX: 8.0 * curve.value,
            sigmaY: 8.0 * curve.value,
          ),
          child: FadeTransition(opacity: curve, child: child),
        );
      },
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
                    l10n.notifPermissionOverlayBody,
                    textAlign: TextAlign.center,
                    style: typography.body.copyWith(
                      color: Colors.white.withValues(alpha: 0.78),
                    ),
                  ),
                  const SizedBox(height: QurafySpacing.space4),
                  QfButton(
                    key: const ValueKey('notification_permission_allow'),
                    label: l10n.notifPermissionDialogAllow,
                    onPressed: onAllow,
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
