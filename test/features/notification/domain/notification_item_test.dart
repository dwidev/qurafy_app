import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/features/notification/domain/entities/notification_item.dart';

void main() {
  group('NotificationItem Entity', () {
    final now = DateTime.now();
    final item = NotificationItem(
      id: 'n-1',
      title: 'Target Hari Ini',
      body: 'Al-Baqarah 1 -> 10',
      category: NotificationCategory.khatam,
      createdAt: now,
      isRead: false,
      targetRoute: '/home/plan',
    );

    test('supports value equality and copyWith', () {
      expect(
        item,
        NotificationItem(
          id: 'n-1',
          title: 'Target Hari Ini',
          body: 'Al-Baqarah 1 -> 10',
          category: NotificationCategory.khatam,
          createdAt: now,
          isRead: false,
          targetRoute: '/home/plan',
        ),
      );

      final readItem = item.copyWith(isRead: true);
      expect(readItem.isRead, isTrue);
      expect(readItem.id, 'n-1');
    });
  });
}
