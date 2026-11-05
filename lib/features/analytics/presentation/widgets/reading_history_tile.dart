import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';

import '../../domain/entities/recent_session_item.dart';

/// Model ringan untuk satu kartu riwayat sesi.
class ReadingHistoryItem {
  /// Judul sesi — nama plan (pribadi) atau "Khatam Bareng" (grup).
  final String title;

  /// Teks tanggal/waktu relatif, mis. "Hari ini, 06:15" atau rentang
  /// "Hari ini, 06:15 - 07:00" bila jam selesai tersedia.
  final String dateText;

  /// Halaman yang dibaca sesi ini, mis. "10 hal".
  ///
  /// Dipertahankan terpisah dari [pagesOrVerses] karena keduanya berbeda:
  /// `pagesOrVerses` adalah rentang posisi ("Hal 120 - 130"), sedangkan ini
  /// jumlah halaman sesi menurut server. Sebelumnya yang kedua tertutup.
  final String? pagesReadText;

  /// Nomor hari rencana, mis. "Hari ke-12". Kosong untuk sesi grup.
  final String? dayLabel;

  /// Juz yang disentuh sesi, mis. "Juz 7". Kosong bila posisi tidak dikirim.
  final String? juzLabel;

  /// Durasi dalam menit (dari `duration.minutes` backend).
  final int durationMinutes;

  /// Ringkasan bacaan, mis. "Hal 120 - 130" atau "55 Ayat".
  final String pagesOrVerses;

  /// Rentang posisi ringkas, mis. "Al-Ma'idah 5:82 → Al-An'am 6:35".
  final String? positionRange;

  final bool isCompleted;

  /// Pribadi atau Khatam Bareng — menentukan ikon, warna, dan label.
  final RecentSessionScope scope;

  const ReadingHistoryItem({
    required this.title,
    required this.dateText,
    required this.durationMinutes,
    required this.pagesOrVerses,
    required this.isCompleted,
    this.scope = RecentSessionScope.personal,
    this.positionRange,
    this.pagesReadText,
    this.dayLabel,
    this.juzLabel,
  });

  bool get isGroup => scope == RecentSessionScope.group;
}

/// Menggabungkan keterangan kecil yang tersedia menjadi satu baris bertitik.
///
/// Semua bagian opsional: bila server tidak mengirim posisi atau nomor hari,
/// baris ini tidak dirender sama sekali agar tidak menyisakan teks kosong.
String? _metaLine(ReadingHistoryItem item) {
  final parts = [?item.dayLabel, ?item.juzLabel, ?item.pagesReadText];
  return parts.isEmpty ? null : parts.join(' · ');
}

class ReadingHistoryTile extends StatelessWidget {
  final ReadingHistoryItem item;
  final VoidCallback? onTap;

  const ReadingHistoryTile({super.key, required this.item, this.onTap});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(QurafySpacing.radiusXl),
      child: Container(
        padding: const EdgeInsets.all(QurafySpacing.space3 + 2),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(QurafySpacing.radiusXl),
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
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Ikon netral: mushaf terbuka (pribadi) atau orang berdua
                // (Khatam Bareng). Warna ikon dibiarkan tenang agar tak banyak
                // aksen hijau di kartu.
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: colors.edgeSoft,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    item.isGroup ? LucideIcons.users : LucideIcons.bookOpenText,
                    size: 18,
                    color: colors.muted,
                  ),
                ),
                const SizedBox(width: QurafySpacing.space3),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Judul + badge scope.
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              item.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: typography.body.copyWith(
                                fontWeight: FontWeight.bold,
                                color: colors.ink,
                                fontSize: 14.0,
                              ),
                            ),
                          ),
                          _ScopeBadge(
                            isGroup: item.isGroup,
                            colors: colors,
                            typography: typography,
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${item.dateText} • ${item.pagesOrVerses}',
                        style: typography.caption.copyWith(
                          color: colors.muted,
                          fontSize: 12.0,
                        ),
                      ),
                      if (item.positionRange != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          item.positionRange!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: typography.caption.copyWith(
                            color: colors.faint,
                            fontSize: 11.0,
                          ),
                        ),
                      ],
                      // Keterangan tambahan yang sebelumnya tidak tampil:
                      // nomor hari rencana, juz, dan jumlah halaman sesi.
                      if (_metaLine(item) case final meta?) ...[
                        const SizedBox(height: 3),
                        Text(
                          meta,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: typography.caption.copyWith(
                            color: colors.faint,
                            fontSize: 10.5,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: QurafySpacing.space2 + 2),
            // Baris bawah: durasi + status.
            Row(
              children: [
                _DurationChip(
                  minutes: item.durationMinutes,
                  colors: colors,
                  typography: typography,
                ),
                const Spacer(),
                _StatusLabel(
                  isCompleted: item.isCompleted,
                  colors: colors,
                  typography: typography,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Badge kecil penanda cakupan: "Pribadi" atau "Khatam Bareng". Netral — warna
/// pembeda cukup dari ikon quran vs orang berdua.
class _ScopeBadge extends StatelessWidget {
  final bool isGroup;
  final QurafyColors colors;
  final dynamic typography;

  const _ScopeBadge({
    required this.isGroup,
    required this.colors,
    required this.typography,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(left: QurafySpacing.space2),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: colors.edgeSoft,
        borderRadius: BorderRadius.circular(QurafySpacing.radiusPill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isGroup ? LucideIcons.users : LucideIcons.bookOpenText,
            size: 11,
            color: colors.muted,
          ),
          const SizedBox(width: 4),
          Text(
            isGroup ? 'Khatam Bareng' : 'Pribadi',
            style: typography.caption.copyWith(
              color: colors.muted,
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

/// Chip durasi dengan ikon jam.
class _DurationChip extends StatelessWidget {
  final int minutes;
  final QurafyColors colors;
  final dynamic typography;

  const _DurationChip({
    required this.minutes,
    required this.colors,
    required this.typography,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: colors.paper,
        borderRadius: BorderRadius.circular(QurafySpacing.radiusPill),
        border: Border.all(color: colors.edgeSoft, width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(LucideIcons.clock, size: 12, color: colors.muted),
          const SizedBox(width: 5),
          Text(
            '$minutes mnt',
            style: typography.caption.copyWith(
              fontWeight: FontWeight.bold,
              color: colors.ink,
              fontSize: 11.5,
            ),
          ),
        ],
      ),
    );
  }
}

/// Label status kecil di kanan bawah kartu.
class _StatusLabel extends StatelessWidget {
  final bool isCompleted;
  final QurafyColors colors;
  final dynamic typography;

  const _StatusLabel({
    required this.isCompleted,
    required this.colors,
    required this.typography,
  });

  @override
  Widget build(BuildContext context) {
    // Hanya status "Selesai" yang memakai hijau aksen — sisanya netral, jadi
    // hijau tetap bermakna (penanda tuntas), bukan hiasan.
    final color = isCompleted ? colors.accent : colors.faint;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          isCompleted ? LucideIcons.check : LucideIcons.clock,
          size: 13,
          color: color,
        ),
        const SizedBox(width: 4),
        Text(
          isCompleted ? 'Selesai' : 'Belum selesai',
          style: typography.caption.copyWith(
            color: color,
            fontSize: 11.0,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
