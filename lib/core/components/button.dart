import 'package:flutter/material.dart';
import 'package:qurafy_app/core/design_system/colors.dart';
import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/core/design_system/typography.dart';

enum QurafyButtonVariant {
  primary,
  secondary,
  ghost,
  activeSelected,
  destructive,
}

enum QurafyButtonSize {
  sm,
  md,
  lg,
}

class QurafyButton extends StatefulWidget {
  final VoidCallback? onPressed;
  final Widget? child;
  final String? label;
  final IconData? icon;
  final QurafyButtonVariant variant;
  final QurafyButtonSize size;

  const QurafyButton({
    super.key,
    this.onPressed,
    this.child,
    this.label,
    this.icon,
    this.variant = QurafyButtonVariant.secondary,
    this.size = QurafyButtonSize.md,
  });

  @override
  State<QurafyButton> createState() => _QurafyButtonState();
}

class _QurafyButtonState extends State<QurafyButton> {
  bool _isPressed = false;

  bool get _isEnabled => widget.onPressed != null;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<QurafyColors>()!;
    final typography = Theme.of(context).extension<QurafyTypography>()!;

    // Resolve color styling
    Color bg = Colors.transparent;
    BorderSide border = BorderSide.none;
    Color textColor = colors.body;

    if (!_isEnabled) {
      bg = widget.variant == QurafyButtonVariant.primary ? colors.edgeSoft : colors.surface;
      border = BorderSide(color: colors.edgeSoft, width: 1);
      textColor = colors.faint;
    } else {
      switch (widget.variant) {
        case QurafyButtonVariant.primary:
          bg = colors.accent;
          textColor = colors.onAccent;
          break;
        case QurafyButtonVariant.secondary:
          bg = colors.surface;
          border = BorderSide(color: colors.edge, width: 1);
          textColor = colors.body;
          break;
        case QurafyButtonVariant.ghost:
          bg = _isPressed ? colors.edgeSoft : Colors.transparent;
          textColor = _isPressed ? colors.body : colors.faint;
          break;
        case QurafyButtonVariant.activeSelected:
          bg = colors.accentSoft;
          border = BorderSide(color: colors.accent.withOpacity(0.5), width: 1);
          textColor = colors.accent;
          break;
        case QurafyButtonVariant.destructive:
          bg = colors.surface;
          border = BorderSide(color: colors.edge, width: 1);
          textColor = colors.body; // deliberate neutral, NOT red per section 7.1
          break;
      }
    }

    // Resolve sizes
    double height = 40.0;
    double paddingHorizontal = 16.0;
    TextStyle style = typography.body;

    switch (widget.size) {
      case QurafyButtonSize.sm:
        height = 28.0;
        paddingHorizontal = 8.0;
        style = typography.label;
        break;
      case QurafyButtonSize.md:
        height = 40.0;
        paddingHorizontal = 16.0;
        style = typography.body;
        break;
      case QurafyButtonSize.lg:
        height = 48.0;
        paddingHorizontal = 20.0;
        style = typography.body.copyWith(fontWeight: FontWeight.w600);
        break;
    }

    final buttonContent = Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (widget.icon != null) ...[
          Icon(widget.icon, size: widget.size == QurafyButtonSize.sm ? 14 : 18, color: textColor),
          if (widget.label != null || widget.child != null)
            const SizedBox(width: QurafySpacing.space2),
        ],
        if (widget.label != null)
          Text(widget.label!, style: style.copyWith(color: textColor))
        else if (widget.child != null)
          widget.child!,
      ],
    );

    return GestureDetector(
      onTapDown: _isEnabled ? (_) => setState(() => _isPressed = true) : null,
      onTapUp: _isEnabled ? (_) => setState(() => _isPressed = false) : null,
      onTapCancel: _isEnabled ? () => setState(() => _isPressed = false) : null,
      onTap: widget.onPressed,
      child: AnimatedContainer(
        duration: QurafyTheme.motionFast, // 100ms per Section 6 & 7.1
        height: height,
        padding: EdgeInsets.symmetric(horizontal: paddingHorizontal),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(QurafySpacing.radiusMd), // radius-md (6.0)
          border: border != BorderSide.none ? Border(
            top: border, bottom: border, left: border, right: border
          ) : null,
        ),
        child: Center(
          widthFactor: 1.0,
          heightFactor: 1.0,
          child: buttonContent,
        ),
      ),
    );
  }
}
