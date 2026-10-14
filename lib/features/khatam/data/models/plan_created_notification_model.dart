import '../../../notification/domain/entities/notification_category.dart';
import '../../domain/entities/plan_created_notification.dart';

/// Bentuk `data.notification` pada respons create plan
/// (`docs/api-contract.md` §3.2).
class PlanCreatedNotificationModel extends PlanCreatedNotification {
  const PlanCreatedNotificationModel({
    required super.notificationId,
    required super.category,
    required super.kind,
    required super.title,
    required super.body,
  });

  /// Mengembalikan null bila teksnya kosong. Server yang menyusun kalimatnya,
  /// dan notifikasi tanpa teks tidak layak ditampilkan.
  static PlanCreatedNotificationModel? tryFromJson(Map<String, dynamic> json) {
    final title = json['title'] as String? ?? '';
    final body = json['body'] as String? ?? '';
    if (title.isEmpty || body.isEmpty) return null;

    return PlanCreatedNotificationModel(
      notificationId: json['notificationId'] as String? ?? '',
      category:
          NotificationCategory.tryParse(json['category'] as String?) ??
          NotificationCategory.pencapaian,
      kind: json['kind'] as String? ?? '',
      title: title,
      body: body,
    );
  }
}
