import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:qurafy_app/core/extensions/context_extension.dart';

/// Judul seragam untuk lembar bawah pemutar: gagang tarik, judul, keterangan.
class PlayerSheetHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final VoidCallback? onClose;

  const PlayerSheetHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Center(
          child: Container(
            width: 36.0,
            height: 4.0,
            decoration: BoxDecoration(
              color: colors.edge,
              borderRadius: BorderRadius.circular(2.0),
            ),
          ),
        ),
        const SizedBox(height: 16.0),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(
                title,
                style: typography.body.copyWith(
                  color: colors.ink,
                  fontSize: 18.0,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            if (onClose != null) ...[
              const SizedBox(width: 8.0),
              InkWell(
                onTap: onClose,
                borderRadius: BorderRadius.circular(20.0),
                child: Padding(
                  padding: const EdgeInsets.all(4.0),
                  child: Icon(LucideIcons.x, size: 20.0, color: colors.muted),
                ),
              ),
            ],
          ],
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 4.0),
          Text(
            subtitle!,
            style: typography.caption.copyWith(color: colors.muted),
          ),
        ],
      ],
    );
  }
}
