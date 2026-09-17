import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';

class HomeAnalyticsTile extends StatelessWidget {
  final VoidCallback? onTap;

  const HomeAnalyticsTile({super.key, this.onTap});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: QurafySpacing.space4,
          vertical: 12,
        ),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: colors.edgeSoft, width: 1),
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: colors.paper,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: colors.edgeSoft, width: 1),
              ),
              child: Icon(LucideIcons.barChart2, size: 16, color: colors.ink),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Statistik & Analisis Bacaan',
                    style: typography.body.copyWith(
                      fontWeight: FontWeight.bold,
                      color: colors.ink,
                      fontSize: 13.5,
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    'Pantau ritme tilawah & konsistensi',
                    style: typography.caption.copyWith(
                      color: colors.muted,
                      fontSize: 11.5,
                    ),
                  ),
                ],
              ),
            ),
            Icon(LucideIcons.chevronRight, size: 16, color: colors.muted),
          ],
        ),
      ),
    );
  }
}
