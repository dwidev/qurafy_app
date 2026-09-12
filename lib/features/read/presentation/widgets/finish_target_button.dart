import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';

class FinishTargetButton extends StatelessWidget {
  final VoidCallback? onPressed;
  final bool isLoading;

  const FinishTargetButton({super.key, this.onPressed, this.isLoading = false});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final isDark = context.theme.brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(QurafySpacing.space6),
      decoration: BoxDecoration(
        color: isDark ? colors.surface : const Color(0xFFF5F5F5),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: colors.edgeSoft, width: 1),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Circular Check Icon Badge
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: isDark ? colors.edgeSoft : const Color(0xFFE5E5E5),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Icon(LucideIcons.check, size: 24, color: colors.ink),
            ),
          ),
          const SizedBox(height: QurafySpacing.space4),

          // Heading Title
          Text(
            "Finished Today's Reading?",
            style: typography.heading.copyWith(
              fontWeight: FontWeight.bold,
              color: colors.ink,
              fontSize: 20,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: QurafySpacing.space2),

          // Description
          Text(
            "Mark this verse target as complete to update your Khatam Planner progress.",
            style: typography.caption.copyWith(
              color: colors.muted,
              fontSize: 12,
              height: 1.4,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: QurafySpacing.space4),

          // Mark as Complete button (using native ElevatedButton style)
          ElevatedButton(
            onPressed: isLoading ? null : onPressed,
            style: ElevatedButton.styleFrom(
              backgroundColor: isDark ? Colors.white : const Color(0xFF171717),
              foregroundColor: isDark ? Colors.black : Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(100),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
            child: isLoading
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(
                    'Mark as complete',
                    style: typography.body.copyWith(
                      color: isDark ? Colors.black : Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
