import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/features/khatam/data/models/plan_created_notification_model.dart';
import 'package:qurafy_app/features/notification/domain/entities/notification_category.dart';

void main() {
  group('PlanCreatedNotificationModel', () {
    // Bentuk `data.notification` pada respons create plan
    // (`docs/api-contract.md` §3.2).
    const jsonNotification = {
      'notificationId': 'a74e1b30-1234-5678-90ab-cdef12345678',
      'category': 'pencapaian',
      'kind': 'first_plan',
      'title': '🌱 Langkah pertamamu dimulai',
      'body': 'Rencana khatammu sudah siap.',
    };

    test('parses data.notification using the API contract field names', () {
      final model = PlanCreatedNotificationModel.tryFromJson(jsonNotification);

      expect(model, isNotNull);
      expect(model!.notificationId, 'a74e1b30-1234-5678-90ab-cdef12345678');
      expect(model.category, NotificationCategory.pencapaian);
      expect(model.kind, 'first_plan');
      expect(model.title, '🌱 Langkah pertamamu dimulai');
      expect(model.body, 'Rencana khatammu sudah siap.');
    });

    test('returns null when the server sends no text to display', () {
      expect(
        PlanCreatedNotificationModel.tryFromJson(const {
          'notificationId': 'n-1',
          'category': 'pencapaian',
          'kind': 'first_plan',
          'title': '',
          'body': '',
        }),
        isNull,
      );
    });
  });
}
