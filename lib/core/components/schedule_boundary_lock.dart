import 'package:flutter/material.dart';
import 'package:qurafy_app/core/design_system/colors.dart';
import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/design_system/typography.dart';

class ScheduleBoundaryLock extends StatelessWidget {
  final Widget child;
  final bool isLocked;
  final String label;

  const ScheduleBoundaryLock({
    super.key,
    required this.child,
    required this.isLocked,
    this.label = 'Bagian besok',
  });

  @override
  Widget build(BuildContext context) {
    if (!isLocked) return child;

    final colors = Theme.of(context).extension<QurafyColors>()!;
    final typography = Theme.of(context).extension<QurafyTypography>()!;

    return Stack(
      children: [
        // The child content gets opacity reduced to 0.4 and ignores pointers (disabled)
        IgnorePointer(
          ignoring: true,
          child: Opacity(
            opacity: 0.4,
            child: child,
          ),
        ),
        // Subtle inline border indicator
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: Center(
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: QurafySpacing.space3,
                vertical: QurafySpacing.space1,
              ),
              decoration: BoxDecoration(
                color: colors.paper,
                borderRadius: BorderRadius.circular(QurafySpacing.radiusPill),
                border: Border.all(color: colors.edge, width: 1),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.lock_outline, size: 12, color: colors.muted),
                  const SizedBox(width: QurafySpacing.space1),
                  Text(
                    label,
                    style: typography.caption.copyWith(
                      color: colors.muted,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
