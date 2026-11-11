import 'package:flutter/material.dart';

import 'package:qurafy_app/core/extensions/context_extension.dart';

/// Judul seragam untuk lembar bawah pemutar: gagang tarik, judul, keterangan.
class PlayerSheetHeader extends StatelessWidget {
  final String title;
  final String? subtitle;

  const PlayerSheetHeader({super.key, required this.title, this.subtitle});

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
        Text(
          title,
          style: typography.body.copyWith(
            color: colors.ink,
            fontSize: 18.0,
            fontWeight: FontWeight.w600,
          ),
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
