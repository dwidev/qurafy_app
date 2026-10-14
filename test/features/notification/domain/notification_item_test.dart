import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/features/notification/domain/entities/notification_category.dart';
import 'package:qurafy_app/features/notification/domain/entities/notification_item.dart';
import 'package:qurafy_app/features/notification/domain/entities/notification_target.dart';

void main() {
  group('NotificationItem Entity', () {
    final now = DateTime.now();
    final item = NotificationItem(
      id: 'n-1',
      title: 'Target Hari Ini',
      body: 'Al-Baqarah 1 -> 10',
      category: NotificationCategory.reminder,
      kind: 'daily',
      createdAt: now,
      isRead: false,
      payload: const {'category': 'reminder'},
    );

    test('supports value equality and copyWith', () {
      expect(
        item,
        NotificationItem(
          id: 'n-1',
          title: 'Target Hari Ini',
          body: 'Al-Baqarah 1 -> 10',
          category: NotificationCategory.reminder,
          kind: 'daily',
          createdAt: now,
          isRead: false,
          payload: const {'category': 'reminder'},
        ),
      );

      final readItem = item.copyWith(isRead: true);
      expect(readItem.isRead, isTrue);
      expect(readItem.id, 'n-1');
    });

    test('resolves target correctly from category and payload', () {
      expect(item.target, isA<KhatamPlanTarget>());

      final hikmahItem = NotificationItem(
        id: 'n-2',
        category: NotificationCategory.hikmah,
        kind: 'daily_verse',
        title: 'Mutiara Ayat',
        body: 'Ayat hari ini',
        createdAt: now,
        payload: const {'verseKey': '3:133'},
      );
      final target = hikmahItem.target;
      expect(target, isA<QuranVerseTarget>());
      expect((target as QuranVerseTarget).chapter, 3);
      expect(target.verse, 133);
    });

    test('recap membuka rekap pekan dari payload.weekStart §5.1', () {
      NotificationItem recapWith(String? weekStart) => NotificationItem(
        id: 'n-3',
        category: NotificationCategory.recap,
        kind: 'weekly_recap',
        title: 'Rekap mingguanmu siap',
        body: 'Pekan 21 - 27 Sep 2026',
        createdAt: now,
        payload: {'weekStart': ?weekStart},
      );

      final target = recapWith('2026-09-21').target;
      expect(target, isA<WeeklyRecapTarget>());
      expect((target as WeeklyRecapTarget).weekStart, '2026-09-21');

      // Tanpa `weekStart` yang terbaca, tidak ada tautan: menebak pekan akan
      // membuka rekap minggu yang salah.
      expect(recapWith(null).target, isNull);
      expect(recapWith('21/09/2026').target, isNull);
      expect(recapWith('2026-09-21T06:00:00Z').target, isNull);
    });
  });
}
