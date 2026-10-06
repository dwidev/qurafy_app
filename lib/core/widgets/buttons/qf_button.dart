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
}

enum QfButtonSize { sm, md, lg }

class QfButton extends StatelessWidget {
  final VoidCallback? onPressed;
  final Widget? child;
  final String? label;
  final IconData? icon;
  final QfButtonVariant variant;
  final QfButtonSize size;

  const QfButton({
    super.key,
    this.onPressed,
    this.child,
    this.label,
    this.icon,
    this.variant = QfButtonVariant.secondary,
    this.size = QfButtonSize.md,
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
      bg =
          (variant == QfButtonVariant.primary ||
              variant == QfButtonVariant.dark)
          ? colors.edgeSoft
          : colors.surface;
      border = BorderSide(color: colors.edgeSoft, width: 1);
      textColor = colors.faint;
    } else {
      switch (variant) {
        case QfButtonVariant.primary:
          bg = colors.accent;
          textColor = colors.onAccent;
          break;
        case QfButtonVariant.dark:
          gradient = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [colors.planSurfaceStart, colors.planSurfaceEnd],
          );
          textColor = Colors.white;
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

    final button = ElevatedButton(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: gradient == null ? bg : Colors.transparent,
        foregroundColor: textColor,
        elevation: 0,
        minimumSize: Size(0, height),
        padding: EdgeInsets.symmetric(horizontal: paddingHorizontal),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(QurafySpacing.radiusMd),
          side: border,
        ),
        shadowColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
      ),
      child: buttonContent,
    );

    // Varian gelap memakai gradasi sebagai latar; tombol di atasnya transparan.
    if (gradient == null) return button;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: gradient,
        borderRadius: BorderRadius.circular(QurafySpacing.radiusMd),
      ),
      child: button,
    );
  }
}
