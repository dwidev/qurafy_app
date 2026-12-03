import 'package:flutter/material.dart';
import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/widgets/audio/qf_reciter_avatar_with_sound_wave.dart';

/// Strip tipis di puncak dashboard selama adzan penuh diputar dari aplikasi.
///
/// Ditempatkan di luar area gulir sehingga tetap terlihat di atas header;
/// latarnya `surface` dengan garis bawah tipis, bukan kartu, supaya tidak
/// bersaing dengan hero header tepat di bawahnya. Avatar qari memakai animasi
/// gelombang yang sama dengan pemilih qari sebagai penanda audio berbunyi.
class QfAdhanPlayingBanner extends StatelessWidget {
  /// Nama waktu sholat yang sedang berbunyi, mis. "Dzuhur".
  final String prayerName;
  final VoidCallback onStop;

  const QfAdhanPlayingBanner({
    super.key,
    required this.prayerName,
    required this.onStop,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
        QurafySpacing.space4,
        MediaQuery.paddingOf(context).top + QurafySpacing.space3,
        QurafySpacing.space2,
        QurafySpacing.space3,
      ),
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border(bottom: BorderSide(color: colors.edgeSoft, width: 1.0)),
      ),
      child: Row(
        children: [
          QfReciterAvatarWithSoundWave(
            assetPath: 'assets/images/adhan/nasser_al_qatami.jpg',
            isSelected: false,
            isPlaying: true,
            hasSampleAudio: false,
            onTogglePlay: null,
            size: 44.0,
            fallbackAvatar: Container(
              color: colors.edgeSoft,
              alignment: Alignment.center,
              child: Text(
                'NQ',
                style: typography.label.copyWith(
                  fontSize: 12.0,
                  fontWeight: FontWeight.w600,
                  color: colors.muted,
                ),
              ),
            ),
          ),
          const SizedBox(width: QurafySpacing.space3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: context.l10n.coreAdhanBannerTitle(prayerName),
                        style: typography.body.copyWith(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w600,
                          color: colors.ink,
                          height: 1.2,
                        ),
                      ),
                      TextSpan(
                        text: ' · Nasser Al Qatami',
                        style: typography.body.copyWith(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                          color: colors.muted,
                          height: 1.2,
                        ),
                      ),
                    ],
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2.0),
                Text(
                  context.l10n.coreAdhanBannerSubtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: typography.body.copyWith(
                    fontSize: 12.0,
                    fontWeight: FontWeight.w500,
                    color: colors.muted,
                    height: 1.2,
                  ),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: onStop,
            style: TextButton.styleFrom(
              foregroundColor: colors.accent,
              minimumSize: const Size(0, 36),
              padding: const EdgeInsets.symmetric(
                horizontal: QurafySpacing.space3,
              ),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text(
              context.l10n.coreStop,
              style: typography.label.copyWith(
                fontSize: 13.0,
                fontWeight: FontWeight.w600,
                color: colors.accent,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
