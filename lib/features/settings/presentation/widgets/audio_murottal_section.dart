import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';

class AudioMurottalSection extends StatelessWidget {
  final bool showAudioPlayer;
  final String reciterName;
  final ValueChanged<bool> onToggleAudioPlayer;
  final VoidCallback onSelectReciter;

  const AudioMurottalSection({
    super.key,
    required this.showAudioPlayer,
    required this.reciterName,
    required this.onToggleAudioPlayer,
    required this.onSelectReciter,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.edgeSoft, width: 1),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: colors.edgeSoft,
                    borderRadius: BorderRadius.circular(QurafySpacing.radiusMd),
                  ),
                  child: Icon(LucideIcons.volume2, size: 18, color: colors.ink),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Tampilkan Pemutar Audio',
                        style: typography.body.copyWith(
                          fontWeight: FontWeight.w600,
                          color: colors.ink,
                          fontSize: 14.0,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Pemutar audio murottal di halaman pembaca',
                        style: typography.caption.copyWith(
                          color: colors.muted,
                          fontSize: 12.0,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Switch.adaptive(
                  value: showAudioPlayer,
                  activeTrackColor: colors.accent,
                  onChanged: onToggleAudioPlayer,
                ),
              ],
            ),
          ),
          if (showAudioPlayer) ...[
            Divider(
              color: colors.edgeSoft,
              height: 1,
              indent: 16,
              endIndent: 16,
            ),
            InkWell(
              onTap: onSelectReciter,
              borderRadius: const BorderRadius.vertical(
                bottom: Radius.circular(16),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: colors.edgeSoft,
                        borderRadius: BorderRadius.circular(
                          QurafySpacing.radiusMd,
                        ),
                      ),
                      child: Icon(LucideIcons.mic, size: 18, color: colors.ink),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Qari Murottal',
                            style: typography.body.copyWith(
                              fontWeight: FontWeight.w600,
                              color: colors.ink,
                              fontSize: 14.0,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            reciterName,
                            style: typography.caption.copyWith(
                              color: colors.accent,
                              fontWeight: FontWeight.w600,
                              fontSize: 12.0,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      LucideIcons.chevronRight,
                      size: 18,
                      color: colors.muted,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
