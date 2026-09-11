import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';

class QuickReadingCard extends StatelessWidget {
  final VoidCallback? onTap;
  final String? tagText;
  final String? rangeText;
  final String? timeText;

  const QuickReadingCard({
    super.key,
    this.onTap,
    this.tagText,
    this.rangeText,
    this.timeText,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final isDark = context.theme.brightness == Brightness.dark;

    final cardBgColor = isDark
        ? const Color(0xFF171717)
        : const Color(0xFF0A0A0A);
    final buttonBgColor = const Color(0xFFFFFFFF);
    final buttonTextColor = const Color(0xFF0A0A0A);

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: cardBgColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDark ? colors.edgeSoft : Colors.transparent,
          width: 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          // Background outline icon at the bottom right
          Positioned(
            right: -16,
            bottom: -20,
            child: Icon(
              LucideIcons.bookOpen,
              size: 110,
              color: Colors.white.withValues(alpha: 0.08),
            ),
          ),
          // Card Content
          Padding(
            padding: const EdgeInsets.all(QurafySpacing.space4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(100),
                  ),
                  child: Text(
                    tagText ?? 'HARI KE-1 • PENDING',
                    style: typography.caption.copyWith(
                      color: Colors.white.withValues(alpha: 0.9),
                      fontWeight: FontWeight.bold,
                      fontSize: 10,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
                const SizedBox(height: QurafySpacing.space3),
                Text(
                  rangeText ?? 'Al-Baqarah 1 → 10',
                  style: typography.heading.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 20,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Icon(
                      LucideIcons.clock,
                      color: Colors.white.withValues(alpha: 0.6),
                      size: 14,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      timeText ?? '± 10 menit tersisa',
                      style: typography.caption.copyWith(
                        color: Colors.white.withValues(alpha: 0.6),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: QurafySpacing.space4),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: onTap,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: buttonBgColor,
                      foregroundColor: buttonTextColor,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text(
                      'Lanjutkan Bacaan',
                      style: typography.body.copyWith(
                        color: buttonTextColor,
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
