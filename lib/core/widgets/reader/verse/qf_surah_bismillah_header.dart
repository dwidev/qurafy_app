import 'package:flutter/material.dart';

import '../../../../features/quran/domain/utils/surah_bismillah_helper.dart';
import '../../../design_system/spacing.dart';
import '../../../extensions/context_extension.dart';

/// Pemisah antar surah untuk layar baca: nama surah (Arab + Latin) lalu baris
/// basmalah Arab — dipakai saat bacaan lintas surah (khatam plan, juz, dll.).
///
/// Nama surah dan keputusan tampil basmalah **berasal dari API** (field
/// `surahName`, `surahNameArabic`, dan `bismillahPre` per ayat); widget ini
/// tidak menyimpan daftar surah sendiri.
///
/// Mengikuti design-system: hanya token warna yang ada (tinta `ink`, pemisah
/// `edgeSoft`), teks Arab memakai `QurafyTypography.getArabicTextStyle` agar
/// mengikuti preferensi font user, dan **tanpa letter-spacing**.
class QfSurahBismillahHeader extends StatelessWidget {
  /// Nama surah Latin dari API, mis. `Al-Baqarah`.
  final String surahName;

  /// Nama surah Arab dari API, mis. `البقرة`.
  final String? surahNameArabic;

  /// Tampilkan baris basmalah Arab. Diputuskan dari `bismillahPre` API.
  final bool showBismillah;

  final String? arabicFontFamily;
  final double? arabicFontSize;

  /// Apakah garis pemisah tipis ditampilkan di atas header.
  final bool showTopDivider;

  const QfSurahBismillahHeader({
    super.key,
    required this.surahName,
    this.surahNameArabic,
    this.showBismillah = true,
    this.arabicFontFamily,
    this.arabicFontSize,
    this.showTopDivider = true,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    final arabicStyle = arabicFontFamily != null || arabicFontSize != null
        ? QurafyTypography.getArabicTextStyle(
            fontFamilyKey: arabicFontFamily,
            fontSize: arabicFontSize,
            color: colors.ink,
          )
        : typography.arabic.copyWith(color: colors.ink);

    final hasArabicName =
        surahNameArabic != null && surahNameArabic!.isNotEmpty;

    return Padding(
      padding: const EdgeInsets.only(
        top: QurafySpacing.space6,
        bottom: QurafySpacing.space6,
      ),
      child: Column(
        children: [
          if (showTopDivider)
            Container(
              width: 32,
              height: 2,
              margin: const EdgeInsets.only(bottom: QurafySpacing.space4),
              decoration: BoxDecoration(
                color: colors.edgeSoft,
                borderRadius: BorderRadius.circular(QurafySpacing.radiusPill),
              ),
            ),
          if (hasArabicName)
            Directionality(
              textDirection: TextDirection.rtl,
              child: Text(
                surahNameArabic!,
                textAlign: TextAlign.center,
                style: typography.heading.copyWith(
                  color: colors.ink,
                  fontSize: 22.0,
                ),
              ),
            ),
          if (surahName.isNotEmpty) ...[
            if (hasArabicName) const SizedBox(height: QurafySpacing.space1),
            Text(
              surahName,
              textAlign: TextAlign.center,
              style: typography.label.copyWith(
                color: colors.muted,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          if (showBismillah) ...[
            const SizedBox(height: QurafySpacing.space3),
            Directionality(
              textDirection: TextDirection.rtl,
              child: Text(
                SurahBismillahHelper.bismillahText,
                textAlign: TextAlign.center,
                style: arabicStyle,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
