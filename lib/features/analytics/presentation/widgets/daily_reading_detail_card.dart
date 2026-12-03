import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/extensions/context_extension.dart';

/// Rincian satu hari setelah batang grafik mingguan diketuk.
///
/// Menjawab pertanyaan yang tidak bisa dijawab grafik batang: pada hari itu,
/// berapa menit dibaca **sendiri** dan berapa menit dibaca **bersama grup**.
/// Batang hanya menunjukkan total gabungan, sehingga pengguna tidak tahu dari
/// mana menitnya berasal — terutama pada hari ketika keduanya sama-sama ada.
///
/// Sumber angka: `WeeklyBarItem` pada payload mingguan (`duration` untuk
/// pribadi, `groupDuration` untuk grup), bukan turunan dari grafik, supaya
/// rincian di sini selalu cocok dengan yang dikirim server.
///
/// **Tanpa permukaan sendiri.** Widget ini bukan kartu: ia dirender di dalam
/// `ReadingBarChart` lewat slot `detail`, jadi latar, sudut, dan bayangan sudah
/// disediakan grafik. Menambahkan kartu di sini akan menghasilkan kartu di
/// dalam kartu — dua garis tepi dan dua bayangan yang saling bertabrakan.
class DailyReadingDetailCard extends StatelessWidget {
  const DailyReadingDetailCard({
    super.key,
    required this.date,
    required this.personalMinutes,
    required this.groupMinutes,
    required this.personalPages,
    required this.groupPages,
    required this.targetMinutes,
    required this.isTargetMet,
    required this.isToday,
  });

  /// Tanggal hari yang dipilih.
  final DateTime date;

  final int personalMinutes;
  final int groupMinutes;
  final int personalPages;
  final int groupPages;

  /// Target harian dalam menit; `0`/null berarti tak ada target.
  final int targetMinutes;

  final bool isTargetMet;
  final bool isToday;

  int get _totalMinutes => personalMinutes + groupMinutes;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    // Nama hari lengkap + tanggal, mis. "Senin, 12 Oktober 2026". Batang hanya
    // berlabel satu huruf hari, yang tak bisa dibedakan antar pekan.
    final l10n = context.l10n;
    final label = DateFormat('EEEE, d MMMM yyyy').format(date.toLocal());

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(LucideIcons.calendarDays, size: 13.0, color: colors.faint),
            const SizedBox(width: 6.0),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: typography.caption.copyWith(
                  color: colors.muted,
                  fontSize: 11.5,
                  letterSpacing: 0.1,
                ),
              ),
            ),
            if (isToday) ...[
              const SizedBox(width: 6.0),
              _Tag(label: l10n.analyticsToday, accent: true),
            ] else if (targetMinutes > 0) ...[
              const SizedBox(width: 6.0),
              _Tag(
                label: isTargetMet
                    ? l10n.analyticsDayDetailTargetMet
                    : l10n.analyticsDayDetailTargetMissed,
                accent: isTargetMet,
              ),
            ],
          ],
        ),
        const SizedBox(height: 10.0),

        // Dua kolom: pribadi & grup. Dipisah garis rambut agar terbaca
        // sebagai perbandingan, bukan tumpukan angka.
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _MinutesColumn(
                  label: l10n.analyticsDayDetailPersonal,
                  minutes: personalMinutes,
                  pages: personalPages,
                  emphasized: personalMinutes >= groupMinutes,
                ),
              ),
              Container(
                width: 1.0,
                margin: const EdgeInsets.symmetric(horizontal: 14.0),
                color: colors.edgeSoft,
              ),
              Expanded(
                child: _MinutesColumn(
                  label: l10n.analyticsDayDetailGroup,
                  minutes: groupMinutes,
                  pages: groupPages,
                  emphasized: groupMinutes > personalMinutes,
                ),
              ),
            ],
          ),
        ),

        if (_totalMinutes > 0) ...[
          const SizedBox(height: 10.0),
          Container(height: 1.0, color: colors.edgeSoft),
          const SizedBox(height: 8.0),
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.analyticsDayDetailTotalMinutes(_totalMinutes),
                  style: typography.caption.copyWith(
                    color: colors.muted,
                    fontSize: 11.0,
                  ),
                ),
              ),
              if (targetMinutes > 0)
                Text(
                  l10n.analyticsDayDetailTargetMinutes(targetMinutes),
                  style: typography.caption.copyWith(
                    color: colors.faint,
                    fontSize: 10.5,
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

/// Satu kolom angka: label kecil di atas, menit besar, lalu halaman.
class _MinutesColumn extends StatelessWidget {
  const _MinutesColumn({
    required this.label,
    required this.minutes,
    required this.pages,
    required this.emphasized,
  });

  final String label;
  final int minutes;
  final int pages;

  /// Kolom dengan menit lebih banyak diberi tinta penuh; yang lebih sedikit
  /// diredupkan — supaya mata langsung tahu mana yang dominan pada hari itu.
  final bool emphasized;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: typography.caption.copyWith(
            color: colors.muted,
            fontSize: 10.5,
          ),
        ),
        const SizedBox(height: 3.0),
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  '$minutes',
                  maxLines: 1,
                  style: typography.body.copyWith(
                    color: emphasized ? colors.ink : colors.body,
                    fontSize: 20.0,
                    fontWeight: FontWeight.w600,
                    height: 1.0,
                    letterSpacing: -0.3,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 3.0),
            Text(
              context.l10n.analyticsUnitMinutes,
              style: typography.caption.copyWith(
                color: colors.muted,
                fontSize: 10.5,
              ),
            ),
          ],
        ),
        const SizedBox(height: 2.0),
        Text(
          pages > 0
              ? context.l10n.analyticsPagesValue(pages)
              : context.l10n.analyticsDayDetailNoReading,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: typography.caption.copyWith(
            color: colors.faint,
            fontSize: 10.0,
          ),
        ),
      ],
    );
  }
}

/// Lencana kecil di kanan kepala kartu: "Hari ini" / "Target tercapai".
class _Tag extends StatelessWidget {
  const _Tag({required this.label, required this.accent});

  final String label;
  final bool accent;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6.0, vertical: 2.0),
      decoration: BoxDecoration(
        color: accent ? colors.accentSoft : colors.edgeSoft,
        borderRadius: BorderRadius.circular(4.0),
      ),
      child: Text(
        label,
        style: typography.caption.copyWith(
          color: accent ? colors.accentDeep : colors.muted,
          fontSize: 9.5,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
