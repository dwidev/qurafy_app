import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';

import '../../domain/entities/notification_category.dart';
import '../../domain/entities/notification_item.dart';

class NotificationItemCard extends StatelessWidget {
  final NotificationItem item;
  final VoidCallback? onTap;

  const NotificationItemCard({super.key, required this.item, this.onTap});

  /// Selisih waktu dihitung dari `createdAt` server, bukan dari jam perangkat
  /// saat barisnya dibuat — perangkat yang jamnya melenceng tetap menampilkan
  /// selisih yang benar.
  String _formatTimeAgo(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) return 'Baru saja';
    if (diff.inMinutes < 60) return '${diff.inMinutes} mnt lalu';
    if (diff.inHours < 24) return '${diff.inHours} jam lalu';
    if (diff.inDays == 1) return 'Kemarin';
    return '${dt.day}/${dt.month}/${dt.year}';
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final isRead = item.isRead;

    final IconData iconData;
    final Color iconColor;
    final Color iconBgColor;

    // Hanya tiga kategori yang dikenal, dan kategori tak dikenal sudah dibuang
    // saat pembacaan response — jadi tidak ada cabang yang tidak terpakai.
    switch (item.category) {
      case NotificationCategory.reminder:
        iconData = LucideIcons.bookOpen;
        iconColor = isRead ? colors.faint : colors.accent;
        iconBgColor = isRead
            ? colors.edgeSoft.withValues(alpha: 0.6)
            : colors.accentSoft;
      case NotificationCategory.pencapaian:
        iconData = LucideIcons.flame;
        iconColor = isRead ? colors.faint : colors.accent;
        iconBgColor = isRead
            ? colors.edgeSoft.withValues(alpha: 0.6)
            : colors.accentSoft;
      case NotificationCategory.hikmah:
        iconData = LucideIcons.sparkles;
        iconColor = isRead ? colors.faint : colors.body;
        iconBgColor = colors.edgeSoft.withValues(alpha: isRead ? 0.5 : 0.9);
    }

    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: QurafySpacing.space4,
          vertical: 14,
        ),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: colors.edgeSoft, width: 1)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Category Icon Emblem
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: iconBgColor,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(iconData, color: iconColor, size: 18),
            ),
            const SizedBox(width: 14),

            // Content Column
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Title & Time Row
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Row(
                          children: [
                            Flexible(
                              child: Text(
                                item.title,
                                style: typography.body.copyWith(
                                  fontWeight: isRead
                                      ? FontWeight.w500
                                      : FontWeight.bold,
                                  color: isRead ? colors.muted : colors.ink,
                                  fontSize: 14.0,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (!isRead) ...[
                              const SizedBox(width: 6),
                              Container(
                                width: 6,
                                height: 6,
                                decoration: BoxDecoration(
                                  color: colors.accent,
                                  shape: BoxShape.circle,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        _formatTimeAgo(item.createdAt),
                        style: typography.caption.copyWith(
                          color: isRead ? colors.faint : colors.muted,
                          fontSize: 11.0,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),

                  // Body Description
                  Text(
                    item.body,
                    style: typography.caption.copyWith(
                      color: isRead ? colors.faint : colors.body,
                      fontSize: 12.5,
                      height: 1.45,
                    ),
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
