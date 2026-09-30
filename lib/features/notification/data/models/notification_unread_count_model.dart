import '../../domain/entities/notification_category.dart';
import '../../domain/entities/notification_unread_count.dart';

class NotificationUnreadCountModel extends NotificationUnreadCount {
  const NotificationUnreadCountModel({super.total, super.byCategory});

  factory NotificationUnreadCountModel.fromJson(Map<String, dynamic> json) {
    final rawByCategory = json['byCategory'];
    final byCategory = <NotificationCategory, int>{};

    if (rawByCategory is Map<String, dynamic>) {
      for (final category in NotificationCategory.values) {
        final value = _toInt(rawByCategory[category.wireValue]);
        if (value != null) byCategory[category] = value;
      }
    }

    return NotificationUnreadCountModel(
      total:
          _toInt(json['total']) ?? byCategory.values.fold(0, (a, b) => a + b),
      byCategory: byCategory,
    );
  }

  static int? _toInt(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '');
  }
}
