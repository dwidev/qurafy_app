import 'package:flutter/material.dart';

import 'package:qurafy_app/core/design_system/spacing.dart';

import 'package:qurafy_app/core/extensions/context_extension.dart';

enum QfButtonVariant {
  primary,
  secondary,
  ghost,
  activeSelected,
  destructive,

  /// Tombol gelap khas Khatam (`planSurface`). Dipakai untuk aksi utama yang
  /// tidak ingin berlatar hijau `accent` — mis. "Mulai grup" di ruang tunggu.
  dark,

  /// Tombol putih solid dengan teks gelap — untuk CTA di atas permukaan gelap
  /// (mis. kartu gradasi Qurafy Pro). Kebalikan dari [dark].
  light,
}

enum QfButtonSize { sm, md, lg }

/// Gradasi gelap elegant yang dipakai oleh `QfButtonVariant.dark` — dan bisa
/// dipakai ulang oleh tombol custom lain yang ingin tetap konsisten.
const LinearGradient kQfDarkGradient = LinearGradient(
  begin: Alignment.topCenter,
  end: Alignment.bottomCenter,
  colors: [Color(0xFF3A3F42), Color(0xFF0D0F10)],
);

class QfButton extends StatelessWidget {
  final VoidCallback? onPressed;
  final Widget? child;
  final String? label;
  final IconData? icon;
  final QfButtonVariant variant;
  final QfButtonSize size;

  /// Kalau `true`, tombol melebar selebar parent-nya (full width).
  /// Gantikan pola `SizedBox(width: double.infinity, child: QfButton(...))`
  /// supaya ripple dan area sentuh menutupi seluruh tombol.
  final bool expand;

  /// Kalau `true`, sudut tombol dibuat pill (bundar penuh) alih-alih radius
  /// default `radiusMd`. Cocok untuk tombol kecil ringkas seperti chip/CTA.
  final bool pill;

  const QfButton({
    super.key,
    this.onPressed,
    this.child,
    this.label,
    this.icon,
    this.variant = QfButtonVariant.secondary,
    this.size = QfButtonSize.md,
    this.expand = false,
    this.pill = false,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    final bool isEnabled = onPressed != null;

    // Resolve color styling
    Color bg = Colors.transparent;
    Gradient? gradient;
    BorderSide border = BorderSide.none;
    Color textColor = colors.body;

    if (!isEnabled) {
      if (variant == QfButtonVariant.light) {
        // Tombol putih di atas permukaan gelap: saat nonaktif tetap terbaca
        // sebagai tombol putih, bukan kotak abu yang terlihat transparan.
        bg = Colors.white.withValues(alpha: 0.72);
        border = BorderSide.none;
        textColor = const Color(0xFF0A0A0A).withValues(alpha: 0.55);
      } else {
        bg =
            (variant == QfButtonVariant.primary ||
                variant == QfButtonVariant.dark)
            ? colors.edgeSoft
            : colors.surface;
        border = BorderSide(color: colors.edgeSoft, width: 1);
        textColor = colors.faint;
      }
    } else {
      switch (variant) {
        case QfButtonVariant.primary:
          bg = colors.accent;
          textColor = colors.onAccent;
          break;
        case QfButtonVariant.dark:
          gradient = kQfDarkGradient;
          textColor = Colors.white;
          break;
        case QfButtonVariant.light:
          bg = Colors.white;
          textColor = const Color(0xFF0A0A0A);
          break;
        case QfButtonVariant.secondary:
          bg = colors.surface;
          border = BorderSide(color: colors.edge, width: 1);
          textColor = colors.body;
          break;
        case QfButtonVariant.ghost:
          bg = Colors.transparent;
          textColor = colors.muted;
          break;
        case QfButtonVariant.activeSelected:
          bg = colors.accentSoft;
          border = BorderSide(
            color: colors.accent.withValues(alpha: 0.5),
            width: 1,
          );
          textColor = colors.accent;
          break;
        case QfButtonVariant.destructive:
          bg = colors.surface;
          border = BorderSide(color: colors.edge, width: 1);
          textColor = colors.body;
          break;
      }
    }

    // Resolve sizes
    double height = 40.0;
    double paddingHorizontal = 16.0;
    TextStyle style = typography.body;

    switch (size) {
      case QfButtonSize.sm:
        height = 28.0;
        paddingHorizontal = 8.0;
        style = typography.label;
        break;
      case QfButtonSize.md:
        height = 40.0;
        paddingHorizontal = 16.0;
        style = typography.body;
        break;
      case QfButtonSize.lg:
        height = 48.0;
        paddingHorizontal = 20.0;
        style = typography.body.copyWith(fontWeight: FontWeight.w600);
        break;
    }

    final String? labelText = label;
    final Widget? childWidget = child;

    final buttonContent = Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (icon != null)
          Icon(icon, size: size == QfButtonSize.sm ? 14 : 18, color: textColor),
        if (icon != null && (labelText != null || childWidget != null))
          const SizedBox(width: QurafySpacing.space2),
        if (labelText != null)
          Flexible(
            child: Text(
              labelText,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: style.copyWith(color: textColor),
            ),
          ),
        if (labelText == null && childWidget != null) childWidget,
      ],
    );

    final radius = BorderRadius.circular(
      pill ? QurafySpacing.radiusPill : QurafySpacing.radiusMd,
    );

    final button = ElevatedButton(
      onPressed: onPressed,
      clipBehavior: Clip.antiAlias,
      style: ElevatedButton.styleFrom(
        backgroundColor: gradient == null ? bg : Colors.transparent,
        foregroundColor: textColor,
        elevation: 0,
        minimumSize: expand ? Size.fromHeight(height) : Size(0, height),
        padding: EdgeInsets.symmetric(horizontal: paddingHorizontal),
        shape: RoundedRectangleBorder(borderRadius: radius, side: border),
        shadowColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        // Tinggi tombol harus sama dengan tinggi area ripple. Dengan
        // `padded` (default M3), tap target dinaikkan ke 48 dan lebih tinggi
        // dari `height`, sehingga splash tak menyentuh tepi atas–bawah.
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      child: buttonContent,
    );

    // Varian gelap memakai gradasi sebagai latar; tombol di atasnya transparan.
    // Border tipis + bayangan halus menyamai kartu gradasi hitam (QfPlanSurface).
    if (gradient == null) return button;
    final gradientButton = DecoratedBox(
      decoration: BoxDecoration(
        gradient: gradient,
        borderRadius: radius,
        border: variant == QfButtonVariant.dark
            ? Border.all(color: colors.planSurfaceBorder, width: 1)
            : null,
        boxShadow: variant == QfButtonVariant.dark
            ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.12),
                  blurRadius: 16,
                  offset: const Offset(0, 4),
                ),
              ]
            : null,
      ),
      child: button,
    );

    // `expand` wajib dipaksa lebar penuh di sini: `DecoratedBox` tidak
    // merentangkan anaknya, jadi tanpa ini gradasi & area ripple hanya selebar
    // konten meski `minimumSize` meminta `infinity`.
    return expand
        ? SizedBox(width: double.infinity, child: gradientButton)
        : gradientButton;
  }
}
