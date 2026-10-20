import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../design_system/spacing.dart';
import '../extensions/context_extension.dart';

/// Jenis status untuk [QfSnackBar]. Menentukan warna aksen dan ikon bawaan.
enum QfSnackBarType { info, success, error, warning }

/// Toast mengambang di atas layar — pengganti `SnackBar` bawaan Material yang
/// polos. Muncul sebagai pill/banner dari atas dengan ikon, pesan, dan animasi
/// slide + fade, lalu menutup sendiri.
///
/// Dipakai lewat API statis:
/// ```dart
/// QfSnackBar.show(context, 'Grup dihapus permanen.');
/// QfSnackBar.success(context, 'Tersimpan.');
/// QfSnackBar.error(context, 'Gagal memuat.');
/// QfSnackBar.warning(context, 'Perhatian.');
/// ```
///
/// Tanpa dependensi tambahan — animasi memakai `flutter_animate` yang sudah ada.
class QfSnackBar {
  QfSnackBar._();

  static const Duration _displayDuration = Duration(milliseconds: 2600);
  static const Duration _animationDuration = Duration(milliseconds: 260);

  /// Menampilkan toast dengan jenis [info] (bawaan).
  static void show(
    BuildContext context,
    String message, {
    QfSnackBarType type = QfSnackBarType.info,
    IconData? icon,
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    _show(
      context,
      message: message,
      type: type,
      icon: icon,
      actionLabel: actionLabel,
      onAction: onAction,
    );
  }

  static void success(
    BuildContext context,
    String message, {
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    _show(
      context,
      message: message,
      type: QfSnackBarType.success,
      actionLabel: actionLabel,
      onAction: onAction,
    );
  }

  static void error(
    BuildContext context,
    String message, {
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    _show(
      context,
      message: message,
      type: QfSnackBarType.error,
      actionLabel: actionLabel,
      onAction: onAction,
    );
  }

  static void warning(
    BuildContext context,
    String message, {
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    _show(
      context,
      message: message,
      type: QfSnackBarType.warning,
      actionLabel: actionLabel,
      onAction: onAction,
    );
  }

  static void _show(
    BuildContext context, {
    required String message,
    required QfSnackBarType type,
    IconData? icon,
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    final overlay = Overlay.of(context, rootOverlay: true);
    late final OverlayEntry entry;
    entry = OverlayEntry(
      builder: (context) => _QfSnackBarWidget(
        message: message,
        type: type,
        icon: icon,
        actionLabel: actionLabel,
        onAction: onAction,
        onDismissed: () {
          if (entry.mounted) entry.remove();
        },
      ),
    );
    overlay.insert(entry);
  }
}

class _QfSnackBarWidget extends StatefulWidget {
  final String message;
  final QfSnackBarType type;
  final IconData? icon;
  final String? actionLabel;
  final VoidCallback? onAction;
  final VoidCallback onDismissed;

  const _QfSnackBarWidget({
    required this.message,
    required this.type,
    required this.onDismissed,
    this.icon,
    this.actionLabel,
    this.onAction,
  });

  @override
  State<_QfSnackBarWidget> createState() => _QfSnackBarWidgetState();
}

class _QfSnackBarWidgetState extends State<_QfSnackBarWidget>
    with SingleTickerProviderStateMixin {
  bool _visible = false;

  @override
  void initState() {
    super.initState();
    // Mulai tersembunyi, lalu muncul di frame berikutnya agar animasi slide
    // dari atas terlihat.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _visible = true);
    });
    // Jadwalkan menutup otomatis.
    Future.delayed(QfSnackBar._displayDuration, _dismiss);
  }

  void _dismiss() async {
    if (!mounted) return;
    setState(() => _visible = false);
    // Beri waktu animasi keluar selesai sebelum benar-benar dihapus.
    await Future.delayed(QfSnackBar._animationDuration);
    if (mounted) widget.onDismissed();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    final (accent, tint, resolvedIcon) = _resolveAppearance(colors);

    return Positioned(
      top: MediaQuery.paddingOf(context).top + QurafySpacing.space3,
      left: QurafySpacing.space4,
      right: QurafySpacing.space4,
      child: IgnorePointer(
        ignoring: !_visible,
        child: AnimatedOpacity(
          opacity: _visible ? 1.0 : 0.0,
          duration: QfSnackBar._animationDuration,
          curve: Curves.easeOut,
          child: AnimatedSlide(
            offset: _visible ? Offset.zero : const Offset(0, -0.4),
            duration: QfSnackBar._animationDuration,
            curve: Curves.easeOutCubic,
            child: Material(
              color: Colors.transparent,
              child: Container(
                decoration: BoxDecoration(
                  color: colors.surface,
                  borderRadius: BorderRadius.circular(QurafySpacing.radiusLg),
                  border: Border.all(color: colors.edge, width: 1.0),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(
                        alpha:
                            context.theme.brightness == Brightness.dark
                            ? 0.4
                            : 0.10,
                      ),
                      blurRadius: 24,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: QurafySpacing.space4,
                  vertical: QurafySpacing.space3,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 34.0,
                      height: 34.0,
                      decoration: BoxDecoration(
                        color: tint,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(resolvedIcon, size: 18.0, color: accent),
                    ),
                    const SizedBox(width: QurafySpacing.space3),
                    Expanded(
                      child: Text(
                        widget.message,
                        style: typography.body.copyWith(
                          color: colors.ink,
                          fontSize: 14.0,
                          fontWeight: FontWeight.w500,
                          height: 1.35,
                        ),
                      ),
                    ),
                    if (widget.actionLabel != null) ...[
                      const SizedBox(width: QurafySpacing.space2),
                      TextButton(
                        onPressed: () {
                          widget.onAction?.call();
                          _dismiss();
                        },
                        style: TextButton.styleFrom(
                          foregroundColor: accent,
                          padding: const EdgeInsets.symmetric(
                            horizontal: QurafySpacing.space2,
                          ),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        child: Text(
                          widget.actionLabel!,
                          style: typography.body.copyWith(
                            color: accent,
                            fontWeight: FontWeight.w600,
                            fontSize: 13.5,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  (Color, Color, IconData) _resolveAppearance(QurafyColors colors) {
    final isDark = context.theme.brightness == Brightness.dark;
    switch (widget.type) {
      case QfSnackBarType.success:
        return (colors.accent, colors.accentSoft, widget.icon ?? LucideIcons.check);
      case QfSnackBarType.error:
        return (
          colors.danger,
          colors.danger.withValues(alpha: isDark ? 0.18 : 0.10),
          widget.icon ?? LucideIcons.alertCircle,
        );
      case QfSnackBarType.warning:
        final amber = isDark ? const Color(0xFFFBBF24) : const Color(0xFFD97706);
        return (
          amber,
          amber.withValues(alpha: isDark ? 0.18 : 0.12),
          widget.icon ?? LucideIcons.alertTriangle,
        );
      case QfSnackBarType.info:
        return (
          colors.body,
          colors.edgeSoft,
          widget.icon ?? LucideIcons.info,
        );
    }
  }
}
