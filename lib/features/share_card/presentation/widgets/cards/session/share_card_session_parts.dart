import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../../../core/extensions/context_extension.dart';
import '../../../../../../core/widgets/reader/mushaf/mushaf_ornaments.dart';
import '../../../share_card_data.dart';
import '../../text/share_card_brand.dart';
import '../../text/share_card_domain_label.dart';

/// Label nama plan di kartu tilawah; kosong bila plan disembunyikan.
class ShareCardSessionPlanLabel extends StatelessWidget {
  final String? text;
  final Color color;
  final TextAlign align;

  const ShareCardSessionPlanLabel({
    super.key,
    required this.text,
    required this.color,
    this.align = TextAlign.center,
  });

  @override
  Widget build(BuildContext context) {
    final text = this.text;
    if (text == null) return const SizedBox.shrink();
    return Text(
      text,
      textAlign: align,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: context.typography.caption.copyWith(
        fontSize: 10.0,
        fontWeight: FontWeight.w500,
        color: color,
      ),
    );
  }
}

/// Satu baris "hari | streak" di kartu tilawah.
class ShareCardSessionMetaLine extends StatelessWidget {
  final String? dayText;
  final String? streakText;
  final Color color;
  final TextAlign align;

  const ShareCardSessionMetaLine({
    super.key,
    required this.dayText,
    required this.streakText,
    required this.color,
    this.align = TextAlign.start,
  });

  @override
  Widget build(BuildContext context) {
    final parts = <String>[?dayText, ?streakText];
    if (parts.isEmpty) return const SizedBox.shrink();
    return Text(
      parts.join(' | '),
      textAlign: align,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: context.typography.caption.copyWith(
        fontSize: 10.0,
        height: 1.4,
        color: color,
      ),
    );
  }
}

/// Pil kecil untuk satu capaian meta, dengan ikon api untuk streak.
class ShareCardSessionChip extends StatelessWidget {
  final String text;
  final bool streak;
  final Color color;
  final Color lineColor;

  const ShareCardSessionChip({
    super.key,
    required this.text,
    required this.color,
    required this.lineColor,
    this.streak = false,
  });

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9.0, vertical: 3.0),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(100.0),
        border: Border.all(color: lineColor, width: 1.0),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (streak) ...[
            Icon(LucideIcons.flame, size: 10.0, color: context.colors.accent),
            const SizedBox(width: 4.0),
          ],
          Text(
            text,
            style: typography.caption.copyWith(fontSize: 9.5, color: color),
          ),
        ],
      ),
    );
  }
}

/// Kumpulan pil meta (hari, streak); kosong bila keduanya tak ada.
class ShareCardSessionMetaChips extends StatelessWidget {
  final String? dayText;
  final String? streakText;
  final Color color;
  final Color lineColor;
  final bool center;

  const ShareCardSessionMetaChips({
    super.key,
    required this.dayText,
    required this.streakText,
    required this.color,
    required this.lineColor,
    this.center = true,
  });

  @override
  Widget build(BuildContext context) {
    if (dayText == null && streakText == null) {
      return const SizedBox.shrink();
    }
    return Wrap(
      alignment: center ? WrapAlignment.center : WrapAlignment.start,
      spacing: 6.0,
      runSpacing: 6.0,
      children: [
        if (dayText != null)
          ShareCardSessionChip(
            text: dayText!,
            color: color,
            lineColor: lineColor,
          ),
        if (streakText != null)
          ShareCardSessionChip(
            text: streakText!,
            color: color,
            lineColor: lineColor,
            streak: true,
          ),
      ],
    );
  }
}

/// Nama surah versi Arab di kartu tilawah.
class ShareCardSessionSurahTitle extends StatelessWidget {
  final String text;
  final double size;
  final Color color;
  final TextAlign align;

  const ShareCardSessionSurahTitle({
    super.key,
    required this.text,
    required this.size,
    required this.color,
    this.align = TextAlign.center,
  });

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      textDirection: TextDirection.rtl,
      textAlign: align,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: context.typography.arabic.copyWith(
        fontSize: size,
        height: 1.3,
        color: color,
      ),
    );
  }
}

/// Rentang bacaan sesi, mis. "Al-Baqarah 1–20".
class ShareCardSessionRange extends StatelessWidget {
  final String text;
  final Color color;
  final TextAlign align;

  const ShareCardSessionRange({
    super.key,
    required this.text,
    required this.color,
    this.align = TextAlign.center,
  });

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      textAlign: align,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: context.typography.caption.copyWith(
        fontSize: 10.0,
        height: 1.45,
        color: color,
      ),
    );
  }
}

/// Angka capaian utama kartu tilawah.
class ShareCardSessionHeadline extends StatelessWidget {
  final String value;
  final double size;
  final Color color;

  const ShareCardSessionHeadline({
    super.key,
    required this.value,
    required this.size,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Text(
      value,
      style: context.typography.heading.copyWith(
        fontSize: size,
        fontWeight: FontWeight.w600,
        height: 1.0,
        color: color,
      ),
    );
  }
}

/// Satuan di samping angka capaian (mis. "menit").
class ShareCardSessionHeadlineUnit extends StatelessWidget {
  final String label;
  final Color color;

  const ShareCardSessionHeadlineUnit({
    super.key,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 7.0),
      child: Text(
        label,
        style: context.typography.body.copyWith(fontSize: 12.0, color: color),
      ),
    );
  }
}

/// Satu kolom capaian tambahan: angka di atas label.
class ShareCardSessionStatColumn extends StatelessWidget {
  final ShareCardStat stat;
  final Color color;
  final Color labelColor;

  const ShareCardSessionStatColumn({
    super.key,
    required this.stat,
    required this.color,
    required this.labelColor,
  });

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          stat.value,
          style: typography.heading.copyWith(
            fontSize: 18.0,
            fontWeight: FontWeight.w600,
            color: color,
          ),
        ),
        const SizedBox(height: 2.0),
        Text(
          stat.label,
          style: typography.caption.copyWith(fontSize: 9.5, color: labelColor),
        ),
      ],
    );
  }
}

/// Baris sumber tilawah di kaki kartu.
class ShareCardSessionSourceLine extends StatelessWidget {
  final String text;
  final Color color;
  final TextAlign align;

  const ShareCardSessionSourceLine({
    super.key,
    required this.text,
    required this.color,
    this.align = TextAlign.center,
  });

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      textAlign: align,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: context.typography.caption.copyWith(fontSize: 9.5, color: color),
    );
  }
}

/// Garis + roset 8 sudut — ornamen geometris Islam yang dipakai mushaf.
class ShareCardSessionOrnament extends StatelessWidget {
  final Color lineColor;
  final Color accentColor;
  final Color dotColor;

  const ShareCardSessionOrnament({
    super.key,
    required this.lineColor,
    required this.accentColor,
    required this.dotColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(width: 28.0, height: 1.0, color: lineColor),
        const SizedBox(width: 8.0),
        SizedBox(
          width: 15.0,
          height: 15.0,
          child: CustomPaint(
            painter: AyahRosettePainter(
              fillColor: Colors.transparent,
              borderColor: accentColor.withValues(alpha: 0.75),
              innerRingColor: accentColor.withValues(alpha: 0.35),
              dotColor: dotColor,
            ),
          ),
        ),
        const SizedBox(width: 8.0),
        Container(width: 28.0, height: 1.0, color: lineColor),
      ],
    );
  }
}

/// Kepala kartu tilawah: brand di kiri, tanggal dan domain di kanan.
class ShareCardSessionHeader extends StatelessWidget {
  final String dateLabel;
  final Color brandColor;
  final Color color;

  const ShareCardSessionHeader({
    super.key,
    required this.dateLabel,
    required this.brandColor,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        ShareCardBrand(color: brandColor),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                dateLabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.typography.caption.copyWith(
                  fontSize: 9.5,
                  color: color,
                ),
              ),
              ShareCardDomainLabel(color: color),
            ],
          ),
        ),
      ],
    );
  }
}
