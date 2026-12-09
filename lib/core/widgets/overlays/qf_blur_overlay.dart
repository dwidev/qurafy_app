import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

/// Overlay standar Qurafy: layar penuh dengan blur + scrim gelap, konten
/// langsung di atasnya, TANPA card/panel/kotak.
///
/// Card hanya dipakai untuk konten yang memang kartu (mis. perayaan trophy),
/// bukan untuk overlay informasi atau izin.
class QfBlurOverlay extends StatelessWidget {
  /// Opasitas scrim di atas blur.
  static const double defaultScrimAlpha = 0.78;

  /// Kekuatan blur saat animasi selesai.
  static const double defaultBlurSigma = 8.0;

  final Widget child;

  /// Label untuk pembaca layar; overlay diperlakukan sebagai dialog.
  final String? semanticsLabel;
  final double scrimAlpha;
  final double blurSigma;

  const QfBlurOverlay({
    super.key,
    required this.child,
    this.semanticsLabel,
    this.scrimAlpha = defaultScrimAlpha,
    this.blurSigma = defaultBlurSigma,
  });

  /// Menampilkan overlay non-dismissible secara default. Mengembalikan nilai
  /// yang dipop oleh konten (atau `null` bila ditutup lewat back).
  static Future<T?> show<T>(
    BuildContext context, {
    required Widget child,
    String? semanticsLabel,
    bool dismissible = false,
    bool rootNavigator = true,
  }) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return showGeneralDialog<T>(
      context: context,
      useRootNavigator: rootNavigator,
      barrierDismissible: dismissible,
      barrierLabel: '',
      barrierColor: Colors.black.withValues(alpha: defaultScrimAlpha),
      transitionDuration: reduceMotion
          ? Duration.zero
          : const Duration(milliseconds: 180),
      pageBuilder: (dialogContext, _, _) => Material(
        type: MaterialType.transparency,
        child: QfBlurOverlay(semanticsLabel: semanticsLabel, child: child),
      ),
      transitionBuilder: (dialogContext, animation, _, dialogChild) {
        if (MediaQuery.disableAnimationsOf(dialogContext)) return dialogChild;
        final curve = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );
        return BackdropFilter(
          filter: ImageFilter.blur(
            sigmaX: defaultBlurSigma * curve.value,
            sigmaY: defaultBlurSigma * curve.value,
          ),
          child: FadeTransition(opacity: curve, child: dialogChild),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final content = child;
    return Semantics(
      scopesRoute: true,
      explicitChildNodes: true,
      label: semanticsLabel,
      child: content,
    );
  }
}
