import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';

import '../../domain/entities/recent_session_item.dart';

/// Model ringan untuk satu kartu riwayat sesi.
class ReadingHistoryItem {
  /// Judul sesi — nama plan (pribadi) atau "Khatam Bareng" (grup).
  final String title;

  /// Teks tanggal/waktu relatif, mis. "Hari ini, 06:15".
  final String dateText;

  /// Durasi dalam menit (dari `durationMinutes` backend).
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
  });

  bool get isGroup => scope == RecentSessionScope.group;
}

class ReadingHistoryTile extends StatelessWidget {
  final ReadingHistoryItem item;
  final VoidCallback? onTap;

  const ReadingHistoryTile({super.key, required this.item, this.onTap});

  /// Warna aksen per scope. Personal memakai hijau tema; grup memakai indigo
  /// agar langsung terbedakan (ikon + warna + label = tiga pembeda).
  Color _accentColor(QurafyColors colors) =>
      item.isGroup ? const Color(0xFF4F46E5) : colors.accent;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final accent = _accentColor(colors);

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
                // Ikon lingkaran beraksen: ceklis (selesai) / buku, dengan
                // varian ikon berbeda untuk grup.
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    item.isGroup
                        ? LucideIcons.users
                        : (item.isCompleted
                              ? LucideIcons.checkCheck
                              : LucideIcons.bookOpen),
                    size: 18,
                    color: accent,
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
                            accent: accent,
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
                  accent: accent,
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

/// Badge kecil penanda cakupan: "Pribadi" atau "Khatam Bareng".
class _ScopeBadge extends StatelessWidget {
  final bool isGroup;
  final Color accent;
  final QurafyColors colors;
  final dynamic typography;

  const _ScopeBadge({
    required this.isGroup,
    required this.accent,
    required this.colors,
    required this.typography,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(left: QurafySpacing.space2),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(QurafySpacing.radiusPill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isGroup ? LucideIcons.users : LucideIcons.user,
            size: 11,
            color: accent,
          ),
          const SizedBox(width: 4),
          Text(
            isGroup ? 'Khatam Bareng' : 'Pribadi',
            style: typography.caption.copyWith(
              color: accent,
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
  final Color accent;
  final QurafyColors colors;
  final dynamic typography;

  const _DurationChip({
    required this.minutes,
    required this.accent,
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
    final color = isCompleted ? colors.accent : colors.faint;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          isCompleted ? LucideIcons.circleCheck : LucideIcons.circleDashed,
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
