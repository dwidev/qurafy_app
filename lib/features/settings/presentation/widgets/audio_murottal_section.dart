import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:qurafy_app/core/extensions/context_extension.dart';

/// Baris pemilih qari murottal di dalam kartu form preferensi bacaan.
class AudioMurottalSection extends StatelessWidget {
  final String reciterName;
  final VoidCallback onSelectReciter;

  const AudioMurottalSection({
    super.key,
    required this.reciterName,
    required this.onSelectReciter,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return InkWell(
      onTap: onSelectReciter,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10.0),
        child: Row(
          children: [
            Icon(LucideIcons.mic, size: 20.0, color: colors.muted),
            const SizedBox(width: 12.0),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Qari murottal',
                    style: typography.body.copyWith(
                      fontWeight: FontWeight.w500,
                      color: colors.ink,
                      fontSize: 14.0,
                    ),
                  ),
                  const SizedBox(height: 2.0),
                  Text(
                    reciterName,
                    style: typography.caption.copyWith(
                      color: colors.muted,
                      fontSize: 12.0,
                    ),
                  ),
                ],
              ),
            ),
            Icon(LucideIcons.chevronRight, size: 18.0, color: colors.muted),
          ],
        ),
      ),
    );
  }
}
