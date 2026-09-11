import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/design_system/spacing.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/router/app_router.dart';

import '../../domain/entities/notification_item.dart';
import '../widgets/notification_item_card.dart';

class NotificationPage extends StatefulWidget {
  const NotificationPage({super.key});

  @override
  State<NotificationPage> createState() => _NotificationPageState();
}

class _NotificationPageState extends State<NotificationPage> {
  int _selectedFilterIndex = 0; // 0: Semua, 1: Khatam, 2: Sholat, 3: Hikmah

  late List<NotificationItem> _notifications;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _notifications = [
      NotificationItem(
        id: 'notif-1',
        title: 'Target Membaca Hari Ini',
        body: 'Jadwal hari ini: Al-Baqarah 1 → 10 (~15 mnt). Mari luangkan waktu sejenak untuk tilawah hari ini.',
        category: NotificationCategory.khatam,
        createdAt: now.subtract(const Duration(minutes: 25)),
        isRead: false,
        targetRoute: AppRouter.planPath,
      ),
      NotificationItem(
        id: 'notif-2',
        title: 'Pencapaian Konsistensi',
        body: 'Alhamdulillah! Anda telah konsisten membaca target harian tanpa terlewat.',
        category: NotificationCategory.milestone,
        createdAt: now.subtract(const Duration(hours: 3)),
        isRead: false,
        targetRoute: AppRouter.planPath,
      ),
      NotificationItem(
        id: 'notif-3',
        title: 'Waktu Sholat Dzuhur',
        body: 'Waktu Dzuhur untuk wilayah Jakarta dan sekitarnya telah tiba (11:58 WIB).',
        category: NotificationCategory.prayer,
        createdAt: now.subtract(const Duration(hours: 5)),
        isRead: true,
        targetRoute: AppRouter.dashboardPath,
      ),
      NotificationItem(
        id: 'notif-4',
        title: 'Mutiara Ayat Hari Ini',
        body: '“Ingatlah, hanya dengan mengingat Allah hati menjadi tenteram.” (QS. Ar-Ra\'d [13]: 28)',
        category: NotificationCategory.wisdom,
        createdAt: now.subtract(const Duration(days: 1)),
        isRead: true,
      ),
    ];
  }

  void _markAllAsRead() {
    setState(() {
      _notifications = _notifications
          .map((n) => n.copyWith(isRead: true))
          .toList();
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Semua pemberitahuan telah ditandai dibaca.'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  void _handleItemTap(NotificationItem item) {
    setState(() {
      _notifications = _notifications.map((n) {
        if (n.id == item.id) {
          return n.copyWith(isRead: true);
        }
        return n;
      }).toList();
    });

    if (item.targetRoute != null) {
      context.go(item.targetRoute!);
    }
  }

  List<NotificationItem> get _filteredNotifications {
    switch (_selectedFilterIndex) {
      case 1:
        return _notifications
            .where(
              (n) =>
                  n.category == NotificationCategory.khatam ||
                  n.category == NotificationCategory.milestone,
            )
            .toList();
      case 2:
        return _notifications
            .where((n) => n.category == NotificationCategory.prayer)
            .toList();
      case 3:
        return _notifications
            .where((n) => n.category == NotificationCategory.wisdom)
            .toList();
      default:
        return _notifications;
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final filtered = _filteredNotifications;
    final hasUnread = _notifications.any((n) => !n.isRead);

    return Scaffold(
      backgroundColor: colors.paper,
      appBar: AppBar(
        backgroundColor: colors.paper,
        elevation: 0,
        centerTitle: false,
        leading: IconButton(
          icon: Icon(LucideIcons.arrowLeft, color: colors.ink, size: 20),
          onPressed: () => context.pop(),
        ),
        title: Text(
          'Pemberitahuan',
          style: typography.heading.copyWith(
            fontWeight: FontWeight.bold,
            color: colors.ink,
          ),
        ),
        actions: [
          if (hasUnread)
            TextButton(
              onPressed: _markAllAsRead,
              child: Text(
                'Tandai Dibaca',
                style: typography.caption.copyWith(
                  color: colors.accent,
                  fontWeight: FontWeight.bold,
                  fontSize: 12.0,
                ),
              ),
            ),
        ],
      ),
      body: Column(
        children: [
          // Category Filter Bar (Clean horizontal pills)
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: QurafySpacing.space4,
              vertical: 8,
            ),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _buildFilterChip('Semua', 0, colors, typography),
                  const SizedBox(width: 8),
                  _buildFilterChip('Rencana Khatam', 1, colors, typography),
                  const SizedBox(width: 8),
                  _buildFilterChip('Waktu Sholat', 2, colors, typography),
                  const SizedBox(width: 8),
                  _buildFilterChip('Hikmah', 3, colors, typography),
                ],
              ),
            ),
          ),
          Divider(color: colors.edgeSoft, height: 1),

          // Notifications List (Seamless Flat List like SurahPage)
          Expanded(
            child: filtered.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32.0),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 52,
                            height: 52,
                            decoration: BoxDecoration(
                              color: colors.edgeSoft,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              LucideIcons.bellOff,
                              size: 22,
                              color: colors.faint,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Belum ada pemberitahuan',
                            style: typography.body.copyWith(
                              fontWeight: FontWeight.bold,
                              color: colors.ink,
                              fontSize: 15.0,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Semua pengingat target khatam dan waktu ibadah akan tampil di sini.',
                            style: typography.caption.copyWith(
                              color: colors.muted,
                              fontSize: 12.5,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView.builder(
                    itemCount: filtered.length,
                    itemBuilder: (context, index) {
                      final item = filtered[index];
                      return NotificationItemCard(
                        item: item,
                        onTap: () => _handleItemTap(item),
                      ).animate().fadeIn(
                        duration: 300.ms,
                        delay: (index * 40).ms,
                        curve: Curves.easeOut,
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(
    String label,
    int index,
    QurafyColors colors,
    QurafyTypography typography,
  ) {
    final isSelected = _selectedFilterIndex == index;
    return InkWell(
      onTap: () {
        setState(() {
          _selectedFilterIndex = index;
        });
      },
      borderRadius: BorderRadius.circular(QurafySpacing.radiusMd),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 6.0),
        decoration: BoxDecoration(
          color: isSelected ? colors.ink : colors.surface,
          borderRadius: BorderRadius.circular(QurafySpacing.radiusMd),
          border: Border.all(
            color: isSelected ? colors.ink : colors.edge,
            width: 1.0,
          ),
        ),
        child: Text(
          label,
          style: typography.caption.copyWith(
            color: isSelected ? colors.paper : colors.body,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
            fontSize: 12.0,
          ),
        ),
      ),
    );
  }
}
