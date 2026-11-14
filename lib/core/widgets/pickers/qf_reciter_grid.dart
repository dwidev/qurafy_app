import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/widgets/audio/qf_reciter_avatar_with_sound_wave.dart';
import 'package:qurafy_app/features/quran/domain/entities/reciter.dart';

/// Grid pemilih qari yang dipakai bersama oleh preferensi bacaan dan pemutar
/// murottal.
///
/// Widget ini hanya menampilkan data dan meneruskan pilihan lewat callback —
/// sumber data, pemutaran cuplikan, dan penutupan sheet tetap urusan pemanggil.
class QfReciterGrid extends StatelessWidget {
  final List<Reciter> reciters;
  final int? selectedReciterId;
  final ValueChanged<Reciter> onSelected;

  /// Qari yang cuplikan audionya sedang diputar.
  final int? previewingReciterId;

  /// Bila `null`, tombol cuplikan tidak ditampilkan sama sekali.
  final ValueChanged<Reciter>? onPreviewToggle;

  final EdgeInsetsGeometry padding;

  const QfReciterGrid({
    super.key,
    required this.reciters,
    required this.selectedReciterId,
    required this.onSelected,
    this.previewingReciterId,
    this.onPreviewToggle,
    this.padding = const EdgeInsets.only(bottom: 24.0),
  });

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      physics: const BouncingScrollPhysics(),
      padding: padding,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisSpacing: 16.0,
        crossAxisSpacing: 8.0,
        mainAxisExtent: 172.0,
      ),
      itemCount: reciters.length,
      itemBuilder: (context, index) {
        final reciter = reciters[index];
        final hasPreview =
            onPreviewToggle != null &&
            (reciter.sampleAudioUrl?.isNotEmpty ?? false);

        return _ReciterCard(
          reciter: reciter,
          isSelected: selectedReciterId == reciter.id,
          isPreviewing: previewingReciterId == reciter.id,
          hasPreview: hasPreview,
          onTap: () => onSelected(reciter),
          onPreviewToggle: hasPreview ? () => onPreviewToggle!(reciter) : null,
        );
      },
    );
  }
}

class _ReciterCard extends StatelessWidget {
  final Reciter reciter;
  final bool isSelected;
  final bool isPreviewing;
  final bool hasPreview;
  final VoidCallback onTap;
  final VoidCallback? onPreviewToggle;

  const _ReciterCard({
    required this.reciter,
    required this.isSelected,
    required this.isPreviewing,
    required this.hasPreview,
    required this.onTap,
    this.onPreviewToggle,
  });

  String get _initials {
    final parts = reciter.displayName.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'Q';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16.0),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4.0, horizontal: 2.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              QfReciterAvatarWithSoundWave(
                key: ValueKey('reciter_avatar_${reciter.id}'),
                assetPath: 'assets/images/reciters/${reciter.id}.jpg',
                isSelected: isSelected,
                isPlaying: isPreviewing,
                hasSampleAudio: hasPreview,
                onTogglePlay: onPreviewToggle,
                fallbackAvatar: Container(
                  color: colors.edgeSoft,
                  alignment: Alignment.center,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(LucideIcons.mic, size: 20.0, color: colors.muted),
                      const SizedBox(height: 2.0),
                      Text(
                        _initials,
                        style: typography.caption.copyWith(
                          color: colors.muted,
                          fontWeight: FontWeight.bold,
                          fontSize: 11.0,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8.0),
              Text(
                reciter.displayName,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: typography.body.copyWith(
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                  color: colors.ink,
                  fontSize: 12.0,
                  height: 1.25,
                ),
              ),
              const SizedBox(height: 4.0),
              if (reciter.style != null && reciter.style!.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6.0,
                    vertical: 2.0,
                  ),
                  decoration: BoxDecoration(
                    color: colors.edgeSoft,
                    borderRadius: BorderRadius.circular(4.0),
                  ),
                  child: Text(
                    reciter.style!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: typography.caption.copyWith(
                      color: colors.muted,
                      fontSize: 10.0,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                )
              else
                const SizedBox(height: 18.0),
            ],
          ),
        ),
      ),
    );
  }
}
