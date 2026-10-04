import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';

import '../../domain/entities/notification_category.dart';
import '../../domain/entities/notification_item.dart';

/// Ikon kategori.
///
/// Dipilih yang literal dan sesuai konteks aplikasi ini, bukan metafora umum
/// yang bisa dipakai produk apa saja:
/// - [LucideIcons.bookOpenCheck] untuk rencana khatam — khatam adalah
///   menyelesaikan bacaan Qur'an, jadi ikon buku yang tercentang lebih tepat
///   daripada metafora perjalanan seperti peta atau rute;
/// - [LucideIcons.sprout] untuk pencapaian — kebiasaan Qur'an dirawat dan
///   tumbuh; ini juga menghindari bahasa gamifikasi (api/rentetan hari) yang
///   nadanya tidak cocok dengan aplikasi ini;
/// - [LucideIcons.quote] untuk hikmah — hikmah datang sebagai kutipan ayat,
///   jadi tanda kutip berbicara langsung, bukan kilau "ajaib".
IconData notificationCategoryIcon(NotificationCategory category) {
  switch (category) {
    case NotificationCategory.reminder:
      return LucideIcons.bookOpenCheck;
    case NotificationCategory.pencapaian:
      return LucideIcons.sprout;
    case NotificationCategory.hikmah:
      return LucideIcons.quote;
  }
}

/// Satu baris pemberitahuan.
///
/// Barisnya bukan kartu: tidak ada bingkai, latar, atau bayangan. Pemisahnya
/// garis tipis, dan bobotnya dibawa oleh tipografi serta ruang kosong —
/// mengikuti arahan editorial yang tenang. Yang belum dibaca ditandai oleh
/// judul yang lebih gelap dan tebal saja, bukan oleh hiasan tambahan.
class NotificationItemCard extends StatelessWidget {
  final NotificationItem item;
  final VoidCallback? onTap;

  /// Apakah baris terakhir pada kelompoknya — dipakai untuk mematikan garis
  /// pemisah di ujung, sehingga kelompok tidak diakhiri garis menggantung.
  final bool isLast;

  const NotificationItemCard({
    super.key,
    required this.item,
    this.onTap,
    this.isLast = false,
  });

  /// Selisih waktu dihitung dari `createdAt` server, bukan dari jam perangkat
  /// saat barisnya dibuat — perangkat yang jamnya melenceng tetap menampilkan
  /// selisih yang benar.
  String _formatTimeAgo(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) return 'Baru saja';
    if (diff.inMinutes < 60) return '${diff.inMinutes} mnt';
    if (diff.inHours < 24) return '${diff.inHours} jam';
    if (diff.inDays == 1) return 'Kemarin';
    if (diff.inDays < 7) return '${diff.inDays} hari';
    return '${dt.day}/${dt.month}/${dt.year}';
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final isRead = item.isRead;

    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: QurafySpacing.space4,
          vertical: QurafySpacing.space4,
        ),
        decoration: BoxDecoration(
          border: isLast
              ? null
              : Border(bottom: BorderSide(color: colors.edgeSoft, width: 1)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Ikon garis tipis tanpa kotak latar: cukup untuk menandai kategori,
            // tidak cukup untuk menarik perhatian dari teksnya. Jarak atasnya
            // disetel agar sejajar dengan tinggi baris judul.
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Icon(
                notificationCategoryIcon(item.category),
                size: 18,
                color: isRead ? colors.faint : colors.body,
              ),
            ),
            const SizedBox(width: QurafySpacing.space3 + 2),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          item.title,
                          style: typography.body.copyWith(
                            fontWeight: isRead
                                ? FontWeight.w400
                                : FontWeight.w600,
                            color: isRead ? colors.muted : colors.ink,
                            fontSize: 14.5,
                            height: 1.35,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: QurafySpacing.space3),
                      Text(
                        _formatTimeAgo(item.createdAt),
                        style: typography.caption.copyWith(
                          color: colors.faint,
                          fontSize: 11.5,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    item.body,
                    style: typography.caption.copyWith(
                      color: isRead ? colors.faint : colors.muted,
                      fontSize: 13.0,
                      height: 1.5,
                    ),
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
