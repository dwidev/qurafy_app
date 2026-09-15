import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/features/settings/domain/entities/user_settings.dart';
import 'package:qurafy_app/features/settings/presentation/widgets/reader_preferences_constants.dart';

class ReaderPreviewCard extends StatelessWidget {
  final UserSettings settings;
  final bool showAudioPlayer;
  final String reciterName;
  final bool? isFloatingHidden;
  final VoidCallback? onToggleHide;

  const ReaderPreviewCard({
    super.key,
    required this.settings,
    required this.showAudioPlayer,
    required this.reciterName,
    this.isFloatingHidden,
    this.onToggleHide,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final isDark = context.theme.brightness == Brightness.dark;
    final currentFontTitle = ReaderPreferencesConstants.getFontTitle(
      settings.arabicFontFamily,
    );
    final isPageMode = settings.readerMode == 'page';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
              ? const [Color(0xFF26292E), Color(0xFF141517)]
              : const [Color(0xFF2A2D33), Color(0xFF111315)],
        ),
        border: Border.all(
          color: isDark
              ? colors.edge.withValues(alpha: 0.7)
              : Colors.white.withValues(alpha: 0.12),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.16),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          // Header Row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'PRATINJAU BACAAN',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: typography.caption.copyWith(
                    fontWeight: FontWeight.bold,
                    color: Colors.white.withValues(alpha: 0.6),
                    fontSize: 10.5,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: colors.accent.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: colors.accent.withValues(alpha: 0.4),
                    width: 1,
                  ),
                ),
                child: Text(
                  '$currentFontTitle · ${settings.arabicFontSize.toInt()} pt',
                  style: typography.caption.copyWith(
                    color: colors.accent,
                    fontWeight: FontWeight.bold,
                    fontSize: 10.5,
                  ),
                ),
              ),
              if (onToggleHide != null && isFloatingHidden != null) ...[
                const SizedBox(width: 8),
                InkWell(
                  onTap: onToggleHide,
                  borderRadius: BorderRadius.circular(6),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.2),
                        width: 1,
                      ),
                    ),
                    child: Icon(
                      isFloatingHidden!
                          ? LucideIcons.chevronUp
                          : LucideIcons.chevronDown,
                      size: 15,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 14),

          // Two Column Stats Row
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'TAMPILAN FORMAT',
                      style: typography.caption.copyWith(
                        color: Colors.white.withValues(alpha: 0.5),
                        fontSize: 9.5,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      isPageMode ? 'Mushaf Halaman' : 'Daftar Ayat',
                      style: typography.body.copyWith(
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                        fontSize: 14.0,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                width: 1,
                height: 32,
                color: Colors.white.withValues(alpha: 0.15),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(left: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'AUDIO MUROTTAL',
                        style: typography.caption.copyWith(
                          color: Colors.white.withValues(alpha: 0.5),
                          fontSize: 9.5,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.5,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        showAudioPlayer ? reciterName : 'Nonaktif',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: typography.body.copyWith(
                          fontWeight: FontWeight.bold,
                          color: showAudioPlayer
                              ? colors.accent
                              : Colors.white.withValues(alpha: 0.6),
                          fontSize: 14.0,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Inner Verse Container
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (isPageMode) ...[
                  Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 2,
                      ),
                      margin: const EdgeInsets.only(bottom: 6),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(100),
                      ),
                      child: Text(
                        'سُورَةُ الْفَاتِحَةِ',
                        style: QurafyTypography.getArabicTextStyle(
                          fontFamilyKey: settings.arabicFontFamily,
                          fontSize: 12.0,
                          color: Colors.white,
                        ),
                        textDirection: TextDirection.rtl,
                      ),
                    ),
                  ),
                  Directionality(
                    textDirection: TextDirection.rtl,
                    child: Text(
                      'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ ﴿١﴾ الْحَمْدُ لِلَّهِ رَبِّ الْعَالَمِينَ ﴿٢﴾ الرَّحْمَٰنِ الرَّحِيمِ ﴿٣﴾',
                      textAlign: TextAlign.center,
                      style: QurafyTypography.getArabicTextStyle(
                        fontFamilyKey: settings.arabicFontFamily,
                        fontSize: (settings.arabicFontSize * 0.50).clamp(
                          14.0,
                          22.0,
                        ),
                        color: Colors.white,
                      ),
                    ),
                  ),
                ] else ...[
                  Directionality(
                    textDirection: TextDirection.rtl,
                    child: Text(
                      'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ',
                      textAlign: TextAlign.right,
                      style: QurafyTypography.getArabicTextStyle(
                        fontFamilyKey: settings.arabicFontFamily,
                        fontSize: settings.arabicFontSize.clamp(20.0, 34.0),
                        color: Colors.white,
                      ),
                    ),
                  ),
                  if (settings.showTransliteration) ...[
                    const SizedBox(height: 6),
                    Text(
                      'Bismillāhir-raḥmānir-raḥīm',
                      style: typography.caption.copyWith(
                        color: colors.accent,
                        fontStyle: FontStyle.italic,
                        fontSize: 12.0,
                      ),
                    ),
                  ],
                  if (settings.showTranslation) ...[
                    const SizedBox(height: 4),
                    Text(
                      'Dengan nama Allah Yang Maha Pengasih, Maha Penyayang.',
                      style: typography.caption.copyWith(
                        color: Colors.white.withValues(alpha: 0.85),
                        height: 1.4,
                        fontSize: 12.0,
                      ),
                    ),
                  ],
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
