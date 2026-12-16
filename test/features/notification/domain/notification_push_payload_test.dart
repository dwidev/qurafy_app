import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/features/notification/domain/entities/notification_category.dart';
import 'package:qurafy_app/features/notification/domain/entities/notification_push_payload.dart';
import 'package:qurafy_app/features/notification/domain/entities/notification_target.dart';

void main() {
  group('NotificationPushPayload', () {
    test('recap meneruskan weekStart ke tujuan §5.7', () {
      final payload = NotificationPushPayload.fromData(const {
        'category': 'recap',
        'kind': 'weekly_recap',
        'notificationId': 'a74e1b30-1234-5678-90ab-cdef12345678',
        'weekStart': '2026-09-21',
      });

      expect(payload.category, NotificationCategory.recap);
      expect(payload.hasNotificationId, isTrue);

      final target = payload.target;
      expect(target, isA<WeeklyRecapTarget>());
      expect((target as WeeklyRecapTarget).weekStart, '2026-09-21');
    });

    test('hikmah meneruskan verseKey ke tujuan', () {
      final payload = NotificationPushPayload.fromData(const {
        'category': 'hikmah',
        'kind': 'daily_verse',
        'verseKey': '3:133',
      });

      final target = payload.target;
      expect(target, isA<QuranVerseTarget>());
      expect((target as QuranVerseTarget).chapter, 3);
      expect(target.verse, 133);
    });

    test('push haid dengan periodId membuka Haid Pause', () {
      final payload = NotificationPushPayload.fromData(const {
        'type': 'haid_pause',
        'periodId': 'period-1',
        'deepLink': 'qurafy://haid/pause',
      });

      expect(payload.isHaidPause, isTrue);
      final target = payload.target;
      expect(target, isA<HaidPauseTarget>());
      expect((target as HaidPauseTarget).periodId, 'period-1');
    });

    test('recap tanpa weekStart tidak punya tujuan', () {
      final payload = NotificationPushPayload.fromData(const {
        'category': 'recap',
        'kind': 'weekly_recap',
      });

      expect(payload.target, isNull);
    });
  });
}
