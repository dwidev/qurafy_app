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
  });
}
