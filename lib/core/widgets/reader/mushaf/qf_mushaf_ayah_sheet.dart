import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:share_plus/share_plus.dart';

import '../../../design_system/spacing.dart';
import '../../../extensions/context_extension.dart';
import '../../../utils/measure_text.dart';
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
/// Identitas ayat, teks, lalu terjemahan — ayat panjang dipotong lebih dulu
/// dan bisa dibuka lewat "Selengkapnya", supaya deretan aksi di bawahnya tidak
/// terdorong keluar layar. Seluruh isi lembar bisa digulir bila layar pendek.
/// Aksi tersimpan diserahkan ke pemanggil lewat [show] supaya statusnya tetap
/// mengikuti data sebenarnya, bukan salinan lokal di dalam lembar.
class QfMushafAyahSheet extends StatefulWidget {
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
      isScrollControlled: true,
      useSafeArea: true,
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
  State<QfMushafAyahSheet> createState() => _QfMushafAyahSheetState();
}

class _QfMushafAyahSheetState extends State<QfMushafAyahSheet> {
  static const int _collapsedArabicLines = 2;
  static const int _collapsedTranslationLines = 3;

  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final arabic = widget.ayahText;
    final translation = widget.translation;
    final hasArabic = arabic != null && arabic.isNotEmpty;
    final hasTranslation = translation != null && translation.isNotEmpty;

    final arabicStyle = TextStyle(
      fontFamily: 'Scheherazade New',
      fontFamilyFallback: const ['Noto Naskh Arabic', 'serif'],
      fontSize: 23.0,
      height: 1.7,
      color: colors.ink,
    );
    final translationStyle = typography.body.copyWith(
      fontSize: 13.0,
      height: 1.6,
      color: colors.muted,
    );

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
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: colors.edgeSoft, width: 1),
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(context).height * 0.85,
            ),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                QurafySpacing.space5,
                QurafySpacing.space2,
                QurafySpacing.space5,
                QurafySpacing.space3,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 32,
                      height: 4,
                      margin: const EdgeInsets.only(
                        bottom: QurafySpacing.space4,
                      ),
                      decoration: BoxDecoration(
                        color: colors.edge,
                        borderRadius: BorderRadius.circular(
                          QurafySpacing.radiusPill,
                        ),
                      ),
                    ),
                  ),
                  _buildHeader(context),
                  if (hasArabic) ...[
                    const SizedBox(height: QurafySpacing.space5),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final collapsible =
                            textExceedsLines(
                              arabic,
                              arabicStyle,
                              constraints.maxWidth,
                              maxLines: _collapsedArabicLines,
                              direction: TextDirection.rtl,
                            ) ||
                            (hasTranslation &&
                                textExceedsLines(
                                  translation,
                                  translationStyle,
                                  constraints.maxWidth,
                                  maxLines: _collapsedTranslationLines,
                                ));

                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              arabic,
                              textDirection: TextDirection.rtl,
                              textAlign: TextAlign.right,
                              maxLines: _expanded
                                  ? null
                                  : _collapsedArabicLines,
                              overflow: _expanded
                                  ? TextOverflow.visible
                                  : TextOverflow.ellipsis,
                              style: arabicStyle,
                            ),
                            if (hasTranslation) ...[
                              const SizedBox(height: QurafySpacing.space4),
                              Container(height: 1, color: colors.edgeSoft),
                              const SizedBox(height: QurafySpacing.space4),
                              Text(
                                translation,
                                maxLines: _expanded
                                    ? null
                                    : _collapsedTranslationLines,
                                overflow: _expanded
                                    ? TextOverflow.visible
                                    : TextOverflow.ellipsis,
                                style: translationStyle,
                              ),
                            ],
                            if (collapsible)
                              Align(
                                alignment: Alignment.centerRight,
                                child: InkWell(
                                  onTap: () =>
                                      setState(() => _expanded = !_expanded),
                                  borderRadius: BorderRadius.circular(8.0),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: QurafySpacing.space1,
                                      vertical: QurafySpacing.space1,
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          _expanded
                                              ? 'Ringkas'
                                              : 'Selengkapnya',
                                          style: typography.caption.copyWith(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w500,
                                            color: colors.muted,
                                          ),
                                        ),
                                        const SizedBox(width: 2.0),
                                        Icon(
                                          _expanded
                                              ? LucideIcons.chevronUp
                                              : LucideIcons.chevronDown,
                                          size: 14,
                                          color: colors.muted,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        );
                      },
                    ),
                  ] else if (hasTranslation) ...[
                    const SizedBox(height: QurafySpacing.space4),
                    Text(
                      translation,
                      maxLines: _expanded ? null : _collapsedTranslationLines,
                      overflow: _expanded
                          ? TextOverflow.visible
                          : TextOverflow.ellipsis,
                      style: translationStyle,
                    ),
                  ],
                  const SizedBox(height: QurafySpacing.space4),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: _SheetAction(
                          icon: LucideIcons.bookOpen,
                          label: 'Tafsir',
                          onTap: () =>
                              Navigator.pop(context, MushafAyahAction.tafsir),
                        ),
                      ),
                      Expanded(
                        child: _SheetAction(
                          icon: widget.isPlaying
                              ? LucideIcons.pause
                              : LucideIcons.play,
                          label: widget.isPlaying ? 'Jeda' : 'Putar',
                          isActive: widget.isPlaying,
                          onTap: () => Navigator.pop(
                            context,
                            MushafAyahAction.playAudio,
                          ),
                        ),
                      ),
                      if (widget.canSave)
                        Expanded(
                          child: _SheetAction(
                            icon: widget.isFavorite
                                ? Icons.favorite
                                : Icons.favorite_border,
                            label: 'Favorit',
                            isActive: widget.isFavorite,
                            // Soft pink hati, sama dengan verse list.
                            activeColor: const Color(0xFFFB7185),
                            onTap: () => Navigator.pop(
                              context,
                              MushafAyahAction.favorite,
                            ),
                          ),
                        ),
                      if (widget.canSave)
                        Expanded(
                          child: _SheetAction(
                            icon: widget.isBookmarked
                                ? Icons.bookmark
                                : Icons.bookmark_border,
                            label: widget.isBookmarked ? 'Tersimpan' : 'Simpan',
                            isActive: widget.isBookmarked,
                            onTap: () => Navigator.pop(
                              context,
                              MushafAyahAction.bookmark,
                            ),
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
                  if (widget.showSaveSession ||
                      widget.showCompleteSchedule) ...[
                    const SizedBox(height: QurafySpacing.space3),
                    QfButton(
                      variant: QfButtonVariant.dark,
                      size: QfButtonSize.md,
                      label: widget.showCompleteSchedule
                          ? 'Selesaikan jadwal'
                          : 'Simpan sesi',
                      icon: widget.showCompleteSchedule
                          ? LucideIcons.check
                          : LucideIcons.bookmarkCheck,
                      expand: true,
                      onPressed: widget.showCompleteSchedule
                          ? () => Navigator.pop(
                              context,
                              MushafAyahAction.completeSchedule,
                            )
                          : widget.saveSessionEnabled
                          ? () => Navigator.pop(
                              context,
                              MushafAyahAction.saveSession,
                            )
                          : null,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.surahName,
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
                'Ayat ${widget.ayahNumber} · Juz ${widget.juzNumber}',
                style: typography.caption.copyWith(
                  fontSize: 11.5,
                  color: colors.muted,
                ),
              ),
            ],
          ),
        ),
        Text(
          mushafArabicDigits(widget.ayahNumber),
          textDirection: TextDirection.rtl,
          style: TextStyle(
            fontFamily: 'Scheherazade New',
            fontFamilyFallback: const ['Noto Naskh Arabic', 'serif'],
            fontSize: 20.0,
            height: 1.0,
            color: colors.accentDeep,
          ),
        ),
        if (widget.surahNameArabic.isNotEmpty) ...[
          const SizedBox(width: QurafySpacing.space3),
          Text(
            widget.surahNameArabic,
            textDirection: TextDirection.rtl,
            style: TextStyle(
              fontFamily: 'Scheherazade New',
              fontFamilyFallback: const ['Noto Naskh Arabic', 'serif'],
              fontSize: 20.0,
              height: 1.0,
              color: colors.muted,
            ),
          ),
        ],
      ],
    );
  }

  /// Membagikan kutipan ayat lalu menutup lembar.
  void _share(BuildContext context) {
    final parts = <String>[
      if (widget.ayahText != null && widget.ayahText!.isNotEmpty)
        '﴿ ${widget.ayahText} ﴾',
      '${widget.surahName}: ${widget.ayahNumber}',
      if (widget.translation != null && widget.translation!.isNotEmpty)
        widget.translation!,
    ];

    Navigator.pop(context);
    SharePlus.instance.share(
      ShareParams(
        text: parts.join('\n\n'),
        subject: '${widget.surahName}: ${widget.ayahNumber}',
      ),
    );
  }
}

/// Satu aksi di deret bawah lembar: ikon di atas, label di bawahnya.
///
/// Susunan vertikal dipilih supaya lima aksi (tafsir, putar, favorit, simpan,
/// bagikan) tetap muat satu baris tanpa label terpotong.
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
      borderRadius: BorderRadius.circular(QurafySpacing.radiusLg),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: QurafySpacing.space2),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 20, color: tone),
            const SizedBox(height: QurafySpacing.space2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: typography.caption.copyWith(
                fontSize: 11.0,
                color: tone,
                fontWeight: isActive ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
