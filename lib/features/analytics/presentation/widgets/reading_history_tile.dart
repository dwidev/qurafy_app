import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/router/app_navigator.dart';
import 'package:qurafy_app/features/share_card/domain/entities/share_card_session_reference.dart';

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

  /// Id jadwal personal untuk kartu bagikan.
  final String? scheduleId;

  /// Id grup & porsi untuk sesi Khatam Bareng; opsional karena kontrak §8.1
  /// belum tentu mengirimnya.
  final String? groupId;
  final String? slotId;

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
    this.scheduleId,
    this.groupId,
    this.slotId,
  });

  bool get isGroup => scope == RecentSessionScope.group;
}

/// Aksi bagikan untuk sesi riwayat: hanya sesi yang sudah **tuntas** dan punya
/// id jadwal/porsi. Sesi yang belum selesai tidak diberi tombol karena kartunya
/// akan menampilkan target yang belum tentu benar-benar dibaca.
VoidCallback? readingHistoryShareAction(
  BuildContext context,
  ReadingHistoryItem item,
) {
  if (!item.isCompleted) return null;

  final scheduleId = item.scheduleId;
  if (scheduleId != null && scheduleId.isNotEmpty) {
    return () => AppNavigator.openShareCardSession(
      context,
      ShareCardScheduleReference(scheduleId),
    );
  }

  final groupId = item.groupId;
  final slotId = item.slotId;
  if (groupId != null &&
      groupId.isNotEmpty &&
      slotId != null &&
      slotId.isNotEmpty) {
    return () => AppNavigator.openShareCardSession(
      context,
      ShareCardRelayReference(groupId: groupId, slotId: slotId),
    );
  }

  return null;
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
  final VoidCallback? onShare;

  const ReadingHistoryTile({
    super.key,
    required this.item,
    this.onTap,
    this.onShare,
  });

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
                if (onShare != null) ...[
                  const SizedBox(width: 8),
                  _ShareButton(onTap: onShare!, colors: colors),
                ],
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
    final l10n = context.l10n;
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
            isGroup
                ? l10n.analyticsHistoryGroup
                : l10n.analyticsHistoryPersonal,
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
            context.l10n.analyticsMinutesValue(minutes),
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
    final l10n = context.l10n;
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
          isCompleted
              ? l10n.analyticsHistoryCompleted
              : l10n.analyticsHistoryIncomplete,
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

/// Tombol bagikan ringkas: lingkaran tenang dengan ikon, duduk di ujung baris
/// bawah agar tidak bersaing dengan judul dan status.
class _ShareButton extends StatelessWidget {
  final VoidCallback onTap;
  final QurafyColors colors;

  const _ShareButton({required this.onTap, required this.colors});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Container(
          width: 28.0,
          height: 28.0,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: colors.paper,
            shape: BoxShape.circle,
            border: Border.all(color: colors.edgeSoft, width: 1),
          ),
          child: Icon(LucideIcons.share2, size: 13.0, color: colors.muted),
        ),
      ),
    );
  }
}
