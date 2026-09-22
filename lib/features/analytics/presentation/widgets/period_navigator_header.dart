import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/extensions/context_extension.dart';

class PeriodNavigatorHeader extends StatelessWidget {
  final String label;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;
  final bool isNextDisabled;

  const PeriodNavigatorHeader({
    super.key,
    required this.label,
    this.onPrevious,
    this.onNext,
    this.isNextDisabled = false,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Container(
      decoration: BoxDecoration(color: colors.surface),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(
            onPressed: onPrevious,
            icon: Icon(
              LucideIcons.chevronLeft,
              size: 20,
              color: onPrevious != null ? colors.ink : colors.faint,
            ),
            splashRadius: 20,
            constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
            padding: EdgeInsets.zero,
          ),
          Text(
            label,
            style: typography.caption.copyWith(
              fontWeight: FontWeight.w600,
              color: colors.body,
            ),
          ),
          IconButton(
            onPressed: isNextDisabled ? null : onNext,
            icon: Icon(
              LucideIcons.chevronRight,
              size: 20,
              color: !isNextDisabled && onNext != null
                  ? colors.ink
                  : colors.faint,
            ),
            splashRadius: 20,
            constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
            padding: EdgeInsets.zero,
          ),
        ],
      ),
    );
  }
}
