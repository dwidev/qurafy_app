import 'package:flutter/material.dart';

import 'package:qurafy_app/core/design_system/spacing.dart';

import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';

class ScheduleBoundaryLock extends StatelessWidget {
  final bool isLocked;
  final Widget child;

  const ScheduleBoundaryLock({
    super.key,
    required this.isLocked,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    if (!isLocked) return child;

    return Stack(
      children: [
        // Faded child content
        Opacity(
          opacity: 0.35, // redup / disabled per §9.2
          child: IgnorePointer(child: child),
        ),
        // Overlay boundary warning
        Positioned.fill(
          child: Container(
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(
              horizontal: QurafySpacing.space4,
            ),
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: QurafySpacing.space3,
                vertical: QurafySpacing.space2,
              ),
              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius: BorderRadius.circular(QurafySpacing.radiusMd),
                border: Border.all(color: colors.edgeSoft, width: 1),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(LucideIcons.lock, size: 14, color: colors.muted),
                  const SizedBox(width: QurafySpacing.space2),
                  Text(
                    context.l10n.readTomorrowSectionLock,
                    style: typography.caption.copyWith(
                      color: colors.muted,
                      fontWeight: FontWeight.w600,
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
