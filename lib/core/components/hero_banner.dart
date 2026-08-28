import 'package:flutter/material.dart';
import 'package:qurafy_app/core/design_system/colors.dart';
import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/design_system/typography.dart';
import 'button.dart';
import 'chip.dart';

class QurafyHeroBanner extends StatelessWidget {
  final String categoryLabel;
  final String title;
  final String description;
  final String actionLabel;
  final VoidCallback? onActionPressed;
  final IconData? anchorIcon;

  const QurafyHeroBanner({
    super.key,
    required this.categoryLabel,
    required this.title,
    required this.description,
    required this.actionLabel,
    this.onActionPressed,
    this.anchorIcon = Icons.auto_awesome_outlined,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<QurafyColors>()!;
    final typography = Theme.of(context).extension<QurafyTypography>()!;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24.0), // radius-lg 20-24px
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            colors.heroGradientStart,
            colors.heroGradientEnd,
          ],
        ),
      ),
      padding: QurafySpacing.all6, // space-6 padding
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Left circle anchor visual
          if (anchorIcon != null) ...[
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: colors.surface,
                shape: BoxShape.circle,
                border: Border.all(color: colors.edge, width: 1),
              ),
              child: Icon(anchorIcon, color: colors.accent, size: 20),
            ),
            const SizedBox(width: QurafySpacing.space4),
          ],
          // Main content
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                QurafyChip(
                  label: categoryLabel.toUpperCase(),
                  variant: QurafyChipVariant.neutral,
                  shape: QurafyChipShape.pill,
                ),
                const SizedBox(height: QurafySpacing.space2),
                Text(
                  title,
                  style: typography.heading.copyWith(
                    fontWeight: FontWeight.bold,
                    color: colors.ink,
                  ),
                ),
                const SizedBox(height: QurafySpacing.space1),
                Text(
                  description,
                  style: typography.body.copyWith(
                    color: colors.muted,
                  ),
                ),
                const SizedBox(height: QurafySpacing.space4),
                // Action on bottom-left or bottom-right. Let's make it inline
                QurafyButton(
                  onPressed: onActionPressed,
                  variant: QurafyButtonVariant.secondary, // Secondary button solid surface
                  size: QurafyButtonSize.sm,
                  label: actionLabel,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
