import 'package:flutter/material.dart';

import '../../../../../core/extensions/context_extension.dart';

/// Baris label setelan: nama di kiri, nilai aktif di kanan.
class ShareCardSectionLabel extends StatelessWidget {
  final String text;
  final String? value;

  const ShareCardSectionLabel({super.key, required this.text, this.value});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Row(
      children: [
        Text(
          text,
          style: typography.caption.copyWith(
            fontSize: 10.5,
            color: colors.faint,
          ),
        ),
        const Spacer(),
        Text(
          value ?? '',
          style: typography.caption.copyWith(
            fontSize: 10.5,
            color: colors.muted,
          ),
        ),
      ],
    );
  }
}
