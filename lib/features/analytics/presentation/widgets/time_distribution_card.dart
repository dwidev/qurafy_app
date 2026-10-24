import 'package:flutter/material.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/qf_progress_bar.dart';
import '../../domain/entities/analytics_speed_insight.dart';
import '../widgets/analytics_section_card.dart';

/// Kartu waktu tilawah: kecepatan, waktu favorit, dan sebaran per waktu salat.
///
/// Bentuk barisnya mengikuti kartu distribusi pada halaman arsip khatam:
/// label + persen di satu baris, bilah penuh selebar kartu di bawahnya, lalu
/// satu keterangan kecil. Peringkat ditandai **hanya** lewat ketebalan huruf
/// pada baris teratas — teks lain tetap `ink` penuh supaya terbaca, dan bilah
/// non-teratas dipudarkan tanpa mengganti warna. Satu hue, beda intensitas.
class TimeDistributionCard extends StatelessWidget {
  final double averageMinutesPerPage;
  final String primeTimeWindow;
  final TimeDistribution timeDistribution;

  const TimeDistributionCard({
    super.key,
    required this.averageMinutesPerPage,
    required this.primeTimeWindow,
    required this.timeDistribution,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    final slots = [
      _TimeSlot(label: 'Subuh', percent: timeDistribution.subuh),
      _TimeSlot(label: 'Dhuha', percent: timeDistribution.dhuha),
      _TimeSlot(label: 'Dzuhur', percent: timeDistribution.dzuhur),
      _TimeSlot(label: 'Ashar', percent: timeDistribution.ashar),
      _TimeSlot(label: 'Maghrib', percent: timeDistribution.maghrib),
      _TimeSlot(label: 'Isya', percent: timeDistribution.isya),
      _TimeSlot(label: 'Malam', percent: timeDistribution.night),
    ];

    final hasDistribution = slots.any((s) => s.percent > 0);
    final peakPercent = slots.fold(
      0,
      (max, s) => s.percent > max ? s.percent : max,
    );

    // Hanya slot dengan porsi > 0 yang ditampilkan. Slot kosong tidak
    // menambah informasi — dan pada periode sepi semuanya nol, sehingga
    // kartu menyusut jadi sekadar ringkasan kecepatan.
    final visibleSlots = slots.where((s) => s.percent > 0).toList();

    final hasSpeed = averageMinutesPerPage > 0;
    final hasPrimeTime =
        primeTimeWindow.trim().isNotEmpty && primeTimeWindow.trim() != '-';

    return AnalyticsSectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AnalyticsCardHeading(
            title: 'Waktu tilawah',
            subtitle: 'Sebaran bacaan menurut waktu salat',
          ),
          const AnalyticsCardRule(),
          AnalyticsMetricGrid(
            metrics: [
              AnalyticsMetric(
                label: 'Kecepatan baca',
                value: hasSpeed
                    ? '${_trimDecimal(averageMinutesPerPage)} mnt/hal'
                    : '-',
              ),
              AnalyticsMetric(
                label: 'Waktu favorit',
                value: hasPrimeTime ? primeTimeWindow : '-',
              ),
            ],
          ),
          if (visibleSlots.isNotEmpty) ...[
            const AnalyticsCardRule(),
            for (var i = 0; i < visibleSlots.length; i++) ...[
              if (i > 0) const SizedBox(height: 9.0),
              _SlotBar(
                slot: visibleSlots[i],
                isPeak: visibleSlots[i].percent == peakPercent,
                isDark: Theme.of(context).brightness == Brightness.dark,
              ),
            ],
          ] else ...[
            const SizedBox(height: 12.0),
            Text(
              hasDistribution
                  ? 'Belum cukup data untuk melihat sebaran waktu.'
                  : 'Belum ada tilawah pada periode ini.',
              style: typography.caption.copyWith(
                color: colors.faint,
                fontSize: 11.5,
                height: 1.4,
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// `3.0` → `3`, `2.4` → `2.4`. Angka bulat tidak perlu desimal palsu.
  static String _trimDecimal(double value) {
    return value == value.roundToDouble()
        ? value.toStringAsFixed(0)
        : value.toStringAsFixed(1);
  }
}

class _SlotBar extends StatelessWidget {
  const _SlotBar({
    required this.slot,
    required this.isPeak,
    required this.isDark,
  });

  final _TimeSlot slot;
  final bool isPeak;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final fraction = (slot.percent / 100).clamp(0.0, 1.0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                slot.label,
                style: typography.body.copyWith(
                  // Teks tidak dipudar: semua label tetap `ink` penuh.
                  color: colors.ink,
                  fontSize: 12.5,
                  fontWeight: isPeak ? FontWeight.w600 : FontWeight.w400,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: QurafySpacing.space2),
            Text(
              '${slot.percent}%',
              style: typography.caption.copyWith(
                color: colors.ink,
                fontSize: 11.5,
                fontWeight: isPeak ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4.0),
        // Hanya bilahnya yang dipudar untuk slot non-teratas — hue tetap satu,
        // yang berbeda cuma intensitas.
        Opacity(
          opacity: isPeak ? 1.0 : 0.42,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(3.0),
            child: SizedBox(
              height: 4.0,
              child: Stack(
                children: [
                  Positioned.fill(child: ColoredBox(color: colors.edgeSoft)),
                  Positioned.fill(
                    child: FractionallySizedBox(
                      alignment: Alignment.centerLeft,
                      widthFactor: fraction,
                      // `DecoratedBox` butuh ukuran dari induknya — di dalam
                      // `Positioned.fill` ia mendapatkannya, sehingga gradient
                      // benar-benar tergambar.
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: qfProgressGradient(isDark: isDark),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _TimeSlot {
  /// Persentase porsi bacaan pada slot ini (0–100), dikirim server apa adanya.
  final int percent;
  final String label;

  const _TimeSlot({required this.label, required this.percent});
}
