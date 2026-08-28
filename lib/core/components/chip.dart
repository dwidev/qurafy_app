import 'package:flutter/material.dart';
import 'package:qurafy_app/core/design_system/colors.dart';
import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/design_system/typography.dart';

enum QurafyChipVariant {
  neutral,
  completed,
  missed,
  activeToday,
}

enum QurafyChipShape {
  square,
  pill,
}

class QurafyChip extends StatelessWidget {
  final String label;
  final QurafyChipVariant variant;
  final QurafyChipShape shape;
  final Widget? icon;

  const QurafyChip({
    super.key,
    required this.label,
    this.variant = QurafyChipVariant.neutral,
    this.shape = QurafyChipShape.square,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<QurafyColors>()!;
    final typography = Theme.of(context).extension<QurafyTypography>()!;

    Color bg = colors.edgeSoft;
    Color textColor = colors.faint;
    TextStyle style = typography.caption;

    switch (variant) {
      case QurafyChipVariant.neutral:
        bg = colors.edgeSoft;
        textColor = colors.faint;
        break;
      case QurafyChipVariant.completed:
        bg = colors.accentSoft;
        textColor = colors.accent;
        break;
      case QurafyChipVariant.missed:
        bg = colors.edgeSoft;
        textColor = colors.muted;
        break;
      case QurafyChipVariant.activeToday:
        bg = colors.accentSoft;
        textColor = colors.accent;
        style = typography.caption.copyWith(fontWeight: FontWeight.bold);
        break;
    }

    final double radius = shape == QurafyChipShape.pill
        ? QurafySpacing.radiusPill
        : QurafySpacing.radiusMd;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: QurafySpacing.space2,
        vertical: 2.0, // space-1/2 equivalent
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(radius),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            icon!,
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: style.copyWith(color: textColor, fontSize: 11),
          ),
        ],
      ),
    );
  }
}
