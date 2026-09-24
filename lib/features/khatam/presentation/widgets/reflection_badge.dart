import 'package:flutter/material.dart';

import '../../../../core/extensions/context_extension.dart';

/// Compact mood reflection chip displayed on completed schedule cards in timeline history.
class ReflectionBadge extends StatelessWidget {
  final String emoji;
  final String? label;
  final VoidCallback? onTap;
  final bool isCompact;

  const ReflectionBadge({
    super.key,
    required this.emoji,
    this.label,
    this.onTap,
    this.isCompact = false,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    final child = Container(
      padding: EdgeInsets.symmetric(
        horizontal: isCompact ? 6.0 : 8.0,
        vertical: 3.0,
      ),
      decoration: BoxDecoration(
        color: colors.edgeSoft,
        borderRadius: BorderRadius.circular(100.0),
        border: Border.all(color: colors.edge, width: 0.8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(emoji, style: TextStyle(fontSize: isCompact ? 11.0 : 12.0)),
          if (!isCompact && label != null && label!.isNotEmpty) ...[
            const SizedBox(width: 4.0),
            Text(
              label!,
              style: typography.caption.copyWith(
                color: colors.body,
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ],
      ),
    );

    if (onTap != null) {
      return GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: child,
      );
    }

    return child;
  }
}
