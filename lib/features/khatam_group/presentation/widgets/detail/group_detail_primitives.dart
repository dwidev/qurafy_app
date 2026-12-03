import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../../core/data/quran_data.dart';
import '../../../../../core/design_system/spacing.dart';
import '../../../../../core/extensions/context_extension.dart';
import '../../../../../core/widgets/buttons/qf_button.dart';
import '../../../../../l10n/generated/app_localizations.dart';

import '../../l10n/khatam_group_labels.dart';
import '../../../domain/entities/khatam_relay_slot.dart';

/// Garis pemisah tipis, meniru pemisah Khatam Plan.
class Hairline extends StatelessWidget {
  final Color color;

  /// Jarak dari kiri (mis. sejajar dengan teks setelah avatar).
  final double inset;

  const Hairline(this.color, {super.key, this.inset = 0});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(left: inset),
      child: Container(height: 1.0, color: color),
    );
  }
}

/// Baris meta tenang untuk satu giliran: halaman, juz, jumlah ayat, lalu jam.
/// Nama surah **tidak** di sini — Arabnya tampil sebagai tipografi tersendiri,
/// latinnnya sudah menjadi bagian rentang ayat. Bagian kosong cukup dilewati.
List<String> slotMetaLine(
  AppLocalizations l10n,
  KhatamRelaySlot slot,
  String time,
) {
  final parts = <String>[];
  final startPage = slot.start?.page;
  final endPage = slot.end?.page;
  if (startPage != null) {
    parts.add(
      endPage != null && endPage != startPage
          ? l10n.khatamGroupPageRange(startPage, endPage)
          : l10n.khatamGroupPageSingle(startPage),
    );
  }
  final startJuz = slot.start?.juz;
  if (startJuz != null) parts.add(l10n.khatamGroupJuz(startJuz));
  if (slot.verseCount != null) {
    parts.add(l10n.coreVerseCountLabel(slot.verseCount!));
  }
  if (time.isNotEmpty) parts.add(time);
  return parts;
}

/// Nama surah Arab dari nomor surah, bila valid.
String? surahArabicOf(int? surah) {
  if (surah == null || surah < 1 || surah > quranSurahs.length) return null;
  return quranSurahs[surah - 1].arabicName;
}

/// Overline status kecil: titik/centang warna + label tenang. Menandai
/// konteks blok tanpa huruf besar semua dan tanpa kotak pil.
class Overline extends StatelessWidget {
  final String label;
  final bool showDone;
  final Color color;

  /// Titik berdenyut pelan — dipakai saat porsi sedang dibaca orang lain, agar
  /// mata tahu ada yang berlangsung sekarang. Tidak dipakai di tempat lain.
  final bool pulse;

  /// Bila `true`, label memakai tinta terang — untuk kartu gelap bergradasi.
  final bool onDark;

  const Overline({
    super.key,
    required this.label,
    required this.showDone,
    required this.color,
    this.pulse = false,
    this.onDark = false,
  });

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;
    final colors = context.colors;

    final dotColor = onDark ? Colors.white : color;
    final labelColor = onDark
        ? Colors.white.withValues(alpha: 0.85)
        : colors.muted;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (showDone)
          Icon(
            // Bulat terisi centang — bahasa "selesai" yang sama dengan kartu
            // jadwal di beranda (checkCircle2), bukan centang telanjang.
            LucideIcons.checkCircle2,
            size: 14.0,
            // Hijau aksen apa pun latarnya — penanda "selesai" satu bahasa warna
            // di seluruh kartu, terang maupun gelap.
            color: colors.accent,
          )
        else if (pulse)
          PulseDot(color: dotColor)
        else
          Container(
            width: 6.0,
            height: 6.0,
            decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
          ),
        const SizedBox(width: 7.0),
        // `Flexible` + ellipsis: label boleh memendek saat ruang sempit (mis.
        // di kartu sempit dengan badge jam di sebelahnya), bukan meluber.
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: typography.body.copyWith(
              color: labelColor,
              fontSize: 13.0,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }
}

/// Titik status yang berdenyut pelan — penanda "sedang berlangsung".
///
/// Menghormati reduce-motion: bila animasi sistem dimatikan, titik tampil
/// tenang tanpa gerak, bukan berkedip terus.
class PulseDot extends StatefulWidget {
  final Color color;

  const PulseDot({super.key, required this.color});

  @override
  State<PulseDot> createState() => _PulseDotState();
}

class _PulseDotState extends State<PulseDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduce) {
      _controller.stop();
      _controller.value = 1.0;
    } else if (!_controller.isAnimating) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      // Denyut halus antara 35% dan penuh — cukup terasa, tidak berisik.
      opacity: Tween<double>(
        begin: 0.35,
        end: 1.0,
      ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut)),
      child: Container(
        width: 7.0,
        height: 7.0,
        decoration: BoxDecoration(color: widget.color, shape: BoxShape.circle),
      ),
    );
  }
}

/// Satu baris meta: bagian dipisah titik tengah tebal tipis, teks tenang.
class MetaLine extends StatelessWidget {
  final List<String> parts;
  final bool onDark;

  const MetaLine({super.key, required this.parts, this.onDark = false});

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;
    final colors = context.colors;

    return Text(
      parts.join(' · '),
      style: typography.body.copyWith(
        color: onDark ? Colors.white.withValues(alpha: 0.72) : colors.muted,
        fontSize: 13.0,
        height: 1.4,
      ),
    );
  }
}

/// Gaya wadah untuk satu blok giliran di layar Detail.
///
/// Blok giliran utama tampil sebagai **kartu gelap bergradasi** — sama seperti
/// kartu target di beranda. `light` disediakan untuk kartu kecil di bilah
/// "Bagian terbuka": kartu terang biasa, bukan gradasi gelap, supaya deretan
/// pilihan tidak menumpuk jadi blok hitam yang berat.
enum BlockTone { active, plain, light }

/// Wadah kartu untuk blok giliran: gradasi gelap diagonal `planSurfaceStart` →
/// `planSurfaceEnd`, sejalan `QfPlanSurface` dan kartu target di beranda.
/// Tone `light` memakai permukaan terang dengan garis tepi tipis.
///
/// [dense] memakai padding lebih rapat — untuk kartu mungil di bilah geser.
class BlockCard extends StatelessWidget {
  final BlockTone tone;
  final Widget child;
  final bool dense;

  const BlockCard({
    super.key,
    required this.tone,
    required this.child,
    this.dense = false,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isDark = context.theme.brightness == Brightness.dark;
    final isLight = tone == BlockTone.light;
    final pad = dense ? QurafySpacing.space3 : QurafySpacing.space4;

    if (isLight) {
      return Container(
        width: double.infinity,
        padding: EdgeInsets.all(pad),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(_blockRadius),
          border: Border.all(color: colors.edge, width: 1),
        ),
        child: child,
      );
    }

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(pad),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(_blockRadius),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [colors.planSurfaceStart, colors.planSurfaceEnd],
        ),
        border: Border.all(color: colors.planSurfaceBorder, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.28 : 0.16),
            blurRadius: 18,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: child,
    );
  }
}

/// Radius seluruh kartu blok giliran — sama dengan permukaan rencana.
const double _blockRadius = 20.0;

/// Satu baris bacaan: rentang ayat (Latin) di kiri, nama surah Arab di kanan —
/// sejajar pada baseline, sama persis seperti kartu target di beranda.
///
/// Nama surah Arab disajikan sebagai tipografi Arab sungguhan (font khusus +
/// arah kanan-ke-kiri), bukan sekadar teks latin berbaur. Bila nomor surah tak
/// dikenal, hanya rentang ayat yang tampil.
///
/// Untuk bagian yang **melintasi dua surah** (`Al-Baqarah 281 – Ali Imran 20`),
/// dua nama Arab ditumpuk **dua baris** di kanan — surah awal di atas, surah
/// akhir di bawah — supaya keduanya terbaca utuh tanpa tercekik ellipsis.
class VerseRangeRow extends StatelessWidget {
  final String range;
  final int? surah;

  /// Nomor surah akhir. Berbeda dari [surah] berarti bagian lintas surah.
  final int? endSurah;

  /// Bila `true`, teks memakai tinta terang — untuk kartu gelap bergradasi.
  final bool onDark;

  /// Ukuran dipadatkan — untuk kartu sempit di bilah "Bagian terbuka".
  final bool compact;

  const VerseRangeRow({
    super.key,
    required this.range,
    required this.surah,
    this.endSurah,
    this.onDark = false,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;

    final name = surahArabicOf(surah);
    // Nama Arab kedua hanya bila bagian benar-benar melintasi dua surah.
    final endName = endSurah != null && endSurah != surah
        ? surahArabicOf(endSurah)
        : null;
    final titleColor = onDark ? Colors.white : context.colors.ink;
    final latinSize = compact ? 17.0 : 22.0;
    final arabicSize = compact ? 19.0 : 24.0;
    final arabicColor = onDark
        ? Colors.white.withValues(alpha: 0.85)
        : context.colors.body;
    final arabicStyle = typography.arabic.copyWith(
      color: arabicColor,
      fontSize: arabicSize,
      fontWeight: FontWeight.w600,
    );

    final isCrossSurah = endName != null && endName.isNotEmpty;

    // Bila compact DAN lintas surah: kedua nama Arab ditampilkan INLINE
    // (bersebelahan) pada SATU BARIS, bukan ditumpuk — agar tinggi kartu
    // stabil & tidak meluber, sekaligus mengikuti komentar desain:
    // "dua nama Arabnya tampil berdampingan".
    final inlineArabic = compact && isCrossSurah;

    return Row(
      crossAxisAlignment: inlineArabic
          ? CrossAxisAlignment.baseline
          : isCrossSurah
          ? CrossAxisAlignment.end
          : CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Expanded(
          child: Text(
            range,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: typography.heading.copyWith(
              color: titleColor,
              fontWeight: FontWeight.w700,
              fontSize: latinSize,
              height: compact ? 1.25 : 1.2,
              letterSpacing: compact ? -0.2 : -0.3,
            ),
          ),
        ),
        if (name != null && name.isNotEmpty) ...[
          SizedBox(width: compact ? 8.0 : 10.0),
          // Arab: lebar alami, menempel di ujung kanan.
          ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: MediaQuery.sizeOf(context).width * 0.42,
            ),
            child: inlineArabic
                ? Row(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Flexible(
                        child: Text(
                          name,
                          textDirection: TextDirection.rtl,
                          style: arabicStyle,
                          maxLines: 1,
                          softWrap: false,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.right,
                        ),
                      ),
                      // Pemisah kecil antara dua nama surah.
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 3.0),
                        child: Text(
                          '–',
                          style: typography.caption.copyWith(
                            color: arabicColor,
                            fontSize: arabicSize * 0.8,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                      ),
                      Flexible(
                        child: Text(
                          endName,
                          textDirection: TextDirection.rtl,
                          style: arabicStyle,
                          maxLines: 1,
                          softWrap: false,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.right,
                        ),
                      ),
                    ],
                  )
                : isCrossSurah
                ? Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        name,
                        textDirection: TextDirection.rtl,
                        style: arabicStyle,
                        maxLines: 1,
                        softWrap: false,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.right,
                      ),
                      Text(
                        endName,
                        textDirection: TextDirection.rtl,
                        style: arabicStyle,
                        maxLines: 1,
                        softWrap: false,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.right,
                      ),
                    ],
                  )
                : Text(
                    name,
                    textDirection: TextDirection.rtl,
                    style: arabicStyle,
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.right,
                  ),
          ),
        ],
      ],
    );
  }
}

/// Badge jam baca pada kartu giliran: jam mulai–selesai dalam satu pil kecil.
///
/// Saat giliran sedang berjalan, badge diberi latar aksen lembut agar menonjol
/// sebagai "buka sekarang"; sebelum/sesudahnya tampil tenang.
class TimeBadge extends StatelessWidget {
  final String label;
  final bool isActive;

  /// Bila `true`, badge memakai tinta terang di atas kaca gelap.
  final bool onDark;

  const TimeBadge({
    super.key,
    required this.label,
    required this.isActive,
    this.onDark = false,
  });

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;
    final colors = context.colors;

    final fg = onDark
        ? (isActive ? Colors.white : Colors.white.withValues(alpha: 0.8))
        : (isActive ? colors.accent : colors.muted);
    final bg = onDark
        ? Colors.white.withValues(alpha: isActive ? 0.16 : 0.10)
        : (isActive ? colors.accentSoft : colors.edgeSoft);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9.0, vertical: 4.0),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(QurafySpacing.radiusPill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(LucideIcons.clock, size: 12.0, color: fg),
          const SizedBox(width: 5.0),
          Text(
            label,
            style: typography.caption.copyWith(
              color: fg,
              fontSize: 12.0,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

/// Tombol bagikan "kaca" di pojok kartu gelap: lingkaran tembus pandang dengan
/// blur latar, garis tepi putih tipis, dan ikon bagikan. Dipakai kartu yang
/// sudah tuntas dibaca, tempat tombol baca tidak lagi ditawarkan.
class GlassShareButton extends StatelessWidget {
  final VoidCallback onTap;

  /// Label aksesibilitas + tooltip tombol; `null` memakai salinan standar.
  final String? label;

  const GlassShareButton({super.key, required this.onTap, this.label});

  @override
  Widget build(BuildContext context) {
    final resolvedLabel = label ?? context.l10n.khatamGroupShareReading;
    return ClipOval(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12.0, sigmaY: 12.0),
        child: Material(
          color: Colors.white.withValues(alpha: 0.12),
          shape: CircleBorder(
            side: BorderSide(
              color: Colors.white.withValues(alpha: 0.24),
              width: 1.0,
            ),
          ),
          child: InkWell(
            onTap: onTap,
            customBorder: const CircleBorder(),
            child: SizedBox(
              width: 40.0,
              height: 40.0,
              child: Tooltip(
                message: resolvedLabel,
                child: Icon(
                  LucideIcons.share2,
                  size: 17.0,
                  color: Colors.white,
                  semanticLabel: resolvedLabel,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Tombol baca lebar: satu-satunya elemen gelap penuh di blok giliran.
class ReadButton extends StatelessWidget {
  final String label;
  final bool isDone;
  final VoidCallback onRead;

  /// Bila `true` (di dalam kartu gelap), tombol dibalik jadi terang: latar
  /// kertas, teks tinta — supaya tetap terlihat, bukan gelap di atas gelap.
  final bool onDark;

  const ReadButton({
    super.key,
    required this.label,
    required this.isDone,
    required this.onRead,
    this.onDark = false,
  });

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;
    final colors = context.colors;

    // Sudah dibaca: tombol tak ditawarkan lagi. Tak ada badge pengganti di sini
    // — penanda "selesai" hidup di overline atas kartu ("Selesai hari ini ·
    // Alhamdulillah"), jadi ruang bawah cukup dibiarkan tenang.
    if (isDone) return const SizedBox.shrink();

    final fg = onDark ? QurafyColors.light.ink : colors.paper;

    // Varian gelap (default) memakai gradasi elegant; varian `onDark` dibalik
    // terang supaya tetap terlihat di atas kartu gelap.
    if (onDark) {
      return SizedBox(
        width: double.infinity,
        height: 48.0,
        child: FilledButton(
          onPressed: onRead,
          style: FilledButton.styleFrom(
            backgroundColor: Colors.white,
            foregroundColor: fg,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(QurafySpacing.radiusLg),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(LucideIcons.bookOpen, size: 17.0, color: fg),
              const SizedBox(width: 9.0),
              Text(
                label,
                style: typography.body.copyWith(
                  color: fg,
                  fontWeight: FontWeight.w600,
                  fontSize: 15.0,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return SizedBox(
      width: double.infinity,
      height: 48.0,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: kQfDarkGradient,
          borderRadius: BorderRadius.circular(QurafySpacing.radiusLg),
          border: Border.all(color: colors.planSurfaceBorder, width: 1),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.12),
              blurRadius: 16,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: FilledButton(
          onPressed: onRead,
          clipBehavior: Clip.antiAlias,
          style: FilledButton.styleFrom(
            backgroundColor: Colors.transparent,
            foregroundColor: fg,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(QurafySpacing.radiusLg),
            ),
            shadowColor: Colors.transparent,
            surfaceTintColor: Colors.transparent,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(LucideIcons.bookOpen, size: 17.0, color: fg),
              const SizedBox(width: 9.0),
              Text(
                label,
                style: typography.body.copyWith(
                  color: fg,
                  fontWeight: FontWeight.w600,
                  fontSize: 15.0,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
