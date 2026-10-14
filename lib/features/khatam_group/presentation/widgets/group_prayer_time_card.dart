import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/qf_progress_bar.dart';
import '../../domain/entities/khatam_group_analytics.dart';

/// Kartu **waktu tilawah grup** — sebaran durasi baca kolektif (detik) menurut
/// waktu sholat (Subuh … Malam), versi grup dari kartu "Distribusi waktu
/// tilawah" di Analitik personal.
///
/// Sumber: [KhatamGroupAnalytics.prayerDistribution] — total **detik** baca
/// grup pada tiap ember (dihitung server dari `startedAt` sesi asli). Karena
/// itu kartu ini menggambarkan **kebiasaan baca nyata**, bukan `timeRange`
/// papan giliran yang cuma perkiraan urutan (`§3.20.0`).
///
/// "Waktu utama" disebut di kepala kartu (dari `primeTimeWindow` server), dan
/// baris ember tertinggi disorot — supaya grup tahu **kapan mereka paling
/// sering berkumpul membaca**.
///
/// Bila belum ada detik baca bertimestamp ([KhatamPrayerDistribution.isEmpty]),
/// ditampilkan pesan jujur, bukan grafik kosong.
class GroupPrayerTimeCard extends StatelessWidget {
  final KhatamPrayerDistribution distribution;

  const GroupPrayerTimeCard({super.key, required this.distribution});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;

    final slots = [
      _Slot(label: 'Subuh', count: distribution.subuh),
      _Slot(label: 'Dhuha', count: distribution.dhuha),
      _Slot(label: 'Dzuhur', count: distribution.dzuhur),
      _Slot(label: 'Ashar', count: distribution.ashar),
      _Slot(label: 'Maghrib', count: distribution.maghrib),
      _Slot(label: 'Isya', count: distribution.isya),
      _Slot(label: 'Malam', count: distribution.night),
    ];

    final total = distribution.total;
    final peak = distribution.peak;
    final primeTimeLabel = distribution.primeTimeLabel;

    return Container(
      padding: QurafySpacing.all4,
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.edgeSoft, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 4,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          LucideIcons.sunrise,
                          size: 14,
                          color: colors.muted,
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            'WAKTU UTAMA',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: typo.caption.copyWith(
                              color: colors.faint,
                              fontSize: 10.0,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      primeTimeLabel.isNotEmpty
                          ? primeTimeLabel
                          : 'Belum cukup sesi',
                      style: typo.body.copyWith(
                        fontWeight: FontWeight.bold,
                        color: primeTimeLabel.isNotEmpty
                            ? colors.ink
                            : colors.muted,
                        fontSize: primeTimeLabel.isNotEmpty ? 14.0 : 12.5,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              Container(width: 1, height: 32, color: colors.edgeSoft),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(left: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            LucideIcons.activity,
                            size: 14,
                            color: colors.muted,
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              'DURASI BACA',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: typo.caption.copyWith(
                                color: colors.faint,
                                fontSize: 10.0,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        total > 0 ? _formatMinutes(total) : '—',
                        style: typo.body.copyWith(
                          fontWeight: FontWeight.bold,
                          color: total > 0 ? colors.ink : colors.muted,
                          fontSize: total > 0 ? 14.0 : 12.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),

          if (total > 0) ...[
            const SizedBox(height: QurafySpacing.space4),
            Divider(color: colors.edgeSoft, height: 1),
            const SizedBox(height: QurafySpacing.space3),
            Text(
              'DISTRIBUSI WAKTU TILAWAH GRUP',
              style: typo.caption.copyWith(
                color: colors.faint,
                fontWeight: FontWeight.bold,
                fontSize: 10.5,
                letterSpacing: 0.8,
              ),
            ),
            const SizedBox(height: QurafySpacing.space3),
            ...slots.map(
              (slot) => _buildRow(
                slot: slot,
                total: total,
                peakCount: peak?.count ?? 0,
                colors: colors,
                typo: typo,
              ),
            ),
          ] else ...[
            const SizedBox(height: QurafySpacing.space3),
            Text(
              'Belum ada sesi baca bertimestamp. Sebaran jam muncul setelah '
              'anggota mulai membaca lewat sesi grup.',
              style: typo.caption.copyWith(
                color: colors.muted,
                fontSize: 12.0,
                height: 1.4,
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// Format detik → label menit yang enak dibaca, mis. `"42 menit"` (dibulatkan
  /// ke atas bila ada sisa detik agar tak menampilkan "0 menit" untuk durasi
  /// singkat).
  static String _formatMinutes(int totalSeconds) {
    final minutes = (totalSeconds / 60).ceil();
    return '$minutes menit';
  }

  Widget _buildRow({
    required _Slot slot,
    required int total,
    required int peakCount,
    required dynamic colors,
    required dynamic typo,
  }) {
    final ratio = total > 0 ? slot.count / total : 0.0;
    final pct = (ratio * 100).floor();
    final isPeak = slot.count == peakCount && peakCount > 0;
    final showGreen = pct > 0;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10.0),
      child: Row(
        children: [
          SizedBox(
            width: 64,
            child: Text(
              slot.label,
              style: typo.caption.copyWith(
                color: isPeak ? colors.ink : colors.muted,
                fontWeight: isPeak ? FontWeight.bold : FontWeight.w500,
                fontSize: 11.5,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: showGreen
                ? QfProgressBar(
                    value: ratio,
                    height: 6.0,
                    borderRadius: BorderRadius.circular(3.0),
                  )
                : Container(
                    height: 6.0,
                    decoration: BoxDecoration(
                      color: colors.edgeSoft,
                      borderRadius: BorderRadius.circular(3.0),
                    ),
                  ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 32,
            child: Text(
              '$pct%',
              textAlign: TextAlign.right,
              style: typo.caption.copyWith(
                color: isPeak ? colors.ink : colors.muted,
                fontWeight: isPeak ? FontWeight.bold : FontWeight.w600,
                fontSize: 11.0,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Slot {
  final String label;
  final int count;

  const _Slot({required this.label, required this.count});
}
