import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:share_plus/share_plus.dart';

import '../../../design_system/spacing.dart';
import '../../../extensions/context_extension.dart';
import '../../buttons/qf_button.dart';
import 'mushaf_ornaments.dart';

/// Aksi tersimpan yang bisa dipilih dari [QfMushafAyahSheet].
///
/// Bagikan tidak termasuk: lembar ini mengerjakannya sendiri karena tidak
/// membutuhkan state aplikasi.
enum MushafAyahAction {
  tafsir,
  bookmark,
  favorite,
  playAudio,
  saveSession,
  completeSchedule,
}

/// Lembar informasi ayat yang muncul saat nomor ayat di mushaf diketuk.
///
/// Isinya tiga lapis tanpa kotak bersarang: identitas ayat (surah, nomor,
/// juz), teks ayat, lalu terjemahan. Aksi tersimpan diserahkan ke pemanggil
/// lewat [show] supaya statusnya tetap mengikuti data sebenarnya, bukan
/// salinan lokal di dalam lembar.
class QfMushafAyahSheet extends StatelessWidget {
  final String surahName;
  final String surahNameArabic;
  final int ayahNumber;
  final int juzNumber;

  /// Teks ayat, dirakit dari kata-kata pada halaman mushaf yang sama.
  final String? ayahText;

  /// Terjemahan Indonesia dari `verses[].translations` (Kemenag).
  final String? translation;

  final bool isBookmarked;
  final bool isFavorite;

  /// Apakah ayat ini sedang diputar.
  final bool isPlaying;

  /// `false` untuk tamu: aksi simpan dan favorit butuh sesi masuk.
  final bool canSave;

  /// Tampilkan aksi "Simpan sesi" (khusus sesi khatam dari mushaf).
  final bool showSaveSession;

  /// Tampilkan aksi "Selesaikan jadwal" (ayat terakhir target).
  final bool showCompleteSchedule;

  /// Tombol simpan sesi aktif? `false` = tampil disabled (ayat <= mulai).
  final bool saveSessionEnabled;

  const QfMushafAyahSheet({
    super.key,
    required this.surahName,
    required this.surahNameArabic,
    required this.ayahNumber,
    this.juzNumber = 1,
    this.ayahText,
    this.translation,
    this.isBookmarked = false,
    this.isFavorite = false,
    this.isPlaying = false,
    this.canSave = true,
    this.showSaveSession = false,
    this.showCompleteSchedule = false,
    this.saveSessionEnabled = true,
  });

  static Future<MushafAyahAction?> show(
    BuildContext context, {
    required String surahName,
    required String surahNameArabic,
    required int ayahNumber,
    int juzNumber = 1,
    String? ayahText,
    String? translation,
    bool isBookmarked = false,
    bool isFavorite = false,
    bool isPlaying = false,
    bool canSave = true,
    bool showSaveSession = false,
    bool showCompleteSchedule = false,
    bool saveSessionEnabled = true,
  }) {
    return showModalBottomSheet<MushafAyahAction>(
      context: context,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.38),
      builder: (_) => QfMushafAyahSheet(
        surahName: surahName,
        surahNameArabic: surahNameArabic,
        ayahNumber: ayahNumber,
        juzNumber: juzNumber,
        ayahText: ayahText,
        translation: translation,
        isBookmarked: isBookmarked,
        isFavorite: isFavorite,
        isPlaying: isPlaying,
        canSave: canSave,
        showSaveSession: showSaveSession,
        showCompleteSchedule: showCompleteSchedule,
        saveSessionEnabled: saveSessionEnabled,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          QurafySpacing.space3,
          0,
          QurafySpacing.space3,
          QurafySpacing.space3,
        ),
        child: Container(
          padding: const EdgeInsets.fromLTRB(
            QurafySpacing.space5,
            QurafySpacing.space2,
            QurafySpacing.space5,
            QurafySpacing.space3,
          ),
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: colors.edgeSoft, width: 1),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 32,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: QurafySpacing.space4),
                  decoration: BoxDecoration(
                    color: colors.edge,
                    borderRadius: BorderRadius.circular(
                      QurafySpacing.radiusPill,
                    ),
                  ),
                ),
              ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          surahName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: typography.body.copyWith(
                            fontSize: 15.0,
                            fontWeight: FontWeight.w600,
                            color: colors.ink,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Ayat $ayahNumber · Juz $juzNumber',
                          style: typography.caption.copyWith(
                            fontSize: 11.5,
                            color: colors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    mushafArabicDigits(ayahNumber),
                    textDirection: TextDirection.rtl,
                    style: TextStyle(
                      fontFamily: 'Scheherazade New',
                      fontFamilyFallback: const ['Noto Naskh Arabic', 'serif'],
                      fontSize: 20.0,
                      height: 1.0,
                      color: colors.accentDeep,
                    ),
                  ),
                  if (surahNameArabic.isNotEmpty) ...[
                    const SizedBox(width: QurafySpacing.space3),
                    Text(
                      surahNameArabic,
                      textDirection: TextDirection.rtl,
                      style: TextStyle(
                        fontFamily: 'Scheherazade New',
                        fontFamilyFallback: const [
                          'Noto Naskh Arabic',
                          'serif',
                        ],
                        fontSize: 20.0,
                        height: 1.0,
                        color: colors.muted,
                      ),
                    ),
                  ],
                ],
              ),
              if (ayahText != null && ayahText!.isNotEmpty) ...[
                const SizedBox(height: QurafySpacing.space5),
                Text(
                  ayahText!,
                  textDirection: TextDirection.rtl,
                  textAlign: TextAlign.right,
                  maxLines: 4,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'Scheherazade New',
                    fontFamilyFallback: const ['Noto Naskh Arabic', 'serif'],
                    fontSize: 23.0,
                    height: 1.7,
                    color: colors.ink,
                  ),
                ),
              ],
              if (translation != null && translation!.isNotEmpty) ...[
                const SizedBox(height: QurafySpacing.space4),
                Container(height: 1, color: colors.edgeSoft),
                const SizedBox(height: QurafySpacing.space4),
                Text(
                  translation!,
                  maxLines: 4,
                  overflow: TextOverflow.ellipsis,
                  style: typography.body.copyWith(
                    fontSize: 13.0,
                    height: 1.6,
                    color: colors.muted,
                  ),
                ),
              ],
              const SizedBox(height: QurafySpacing.space4),
              QfButton(
                variant: QfButtonVariant.secondary,
                size: QfButtonSize.md,
                label: 'Tafsir ayat ini',
                icon: LucideIcons.messageCircle,
                expand: true,
                onPressed: () =>
                    Navigator.pop(context, MushafAyahAction.tafsir),
              ),
              const SizedBox(height: QurafySpacing.space3),
              Row(
                children: [
                  Expanded(
                    child: _SheetAction(
                      icon: isPlaying ? LucideIcons.pause : LucideIcons.play,
                      label: isPlaying ? 'Jeda' : 'Putar',
                      isActive: isPlaying,
                      onTap: () =>
                          Navigator.pop(context, MushafAyahAction.playAudio),
                    ),
                  ),
                  if (canSave)
                    Expanded(
                      child: _SheetAction(
                        icon: isFavorite
                            ? Icons.favorite
                            : Icons.favorite_border,
                        label: 'Favorit',
                        isActive: isFavorite,
                        // Soft pink hati, sama dengan verse list.
                        activeColor: const Color(0xFFFB7185),
                        onTap: () =>
                            Navigator.pop(context, MushafAyahAction.favorite),
                      ),
                    ),
                  if (canSave)
                    Expanded(
                      child: _SheetAction(
                        icon: isBookmarked
                            ? Icons.bookmark
                            : Icons.bookmark_border,
                        label: isBookmarked ? 'Tersimpan' : 'Simpan',
                        isActive: isBookmarked,
                        onTap: () =>
                            Navigator.pop(context, MushafAyahAction.bookmark),
                      ),
                    ),
                  Expanded(
                    child: _SheetAction(
                      icon: LucideIcons.share,
                      label: 'Bagikan',
                      onTap: () => _share(context),
                    ),
                  ),
                ],
              ),
              if (showSaveSession || showCompleteSchedule) ...[
                const SizedBox(height: QurafySpacing.space3),
                QfButton(
                  variant: QfButtonVariant.dark,
                  size: QfButtonSize.md,
                  label: showCompleteSchedule
                      ? 'Selesaikan jadwal'
                      : 'Simpan sesi',
                  icon: showCompleteSchedule
                      ? LucideIcons.check
                      : LucideIcons.bookmarkCheck,
                  expand: true,
                  onPressed: showCompleteSchedule
                      ? () => Navigator.pop(
                          context,
                          MushafAyahAction.completeSchedule,
                        )
                      : saveSessionEnabled
                      ? () =>
                            Navigator.pop(context, MushafAyahAction.saveSession)
                      : null,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  /// Membagikan kutipan ayat lalu menutup lembar.
  void _share(BuildContext context) {
    final parts = <String>[
      if (ayahText != null && ayahText!.isNotEmpty) '﴿ $ayahText ﴾',
      '$surahName: $ayahNumber',
      if (translation != null && translation!.isNotEmpty) translation!,
    ];

    Navigator.pop(context);
    SharePlus.instance.share(
      ShareParams(text: parts.join('\n\n'), subject: '$surahName: $ayahNumber'),
    );
  }
}

class _SheetAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isActive;
  final Color? activeColor;
  final VoidCallback onTap;

  const _SheetAction({
    required this.icon,
    required this.label,
    required this.onTap,
    this.isActive = false,
    this.activeColor,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final tone = isActive ? (activeColor ?? colors.accentDeep) : colors.muted;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(QurafySpacing.radiusXl),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: QurafySpacing.space3),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 17, color: tone),
            const SizedBox(width: QurafySpacing.space2),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: typography.caption.copyWith(
                  fontSize: 12.0,
                  color: tone,
                  fontWeight: isActive ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
