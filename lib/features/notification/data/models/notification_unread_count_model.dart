import '../../domain/entities/notification_category.dart';
import '../../domain/entities/notification_unread_count.dart';

class NotificationUnreadCountModel extends NotificationUnreadCount {
  const NotificationUnreadCountModel({super.total, super.byCategory});

  /// Membaca respons `GET /notifications/unread-count` (§5.4):
  /// `{ "total": 12, "byCategory": { "reminder": 3, ... } }`.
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

  /// Membaca respons `POST /notifications/read-all` (§5.3), yang **tidak**
  /// memakai `total`/`byCategory` melainkan `{ "updatedCount": 7,
  /// "unreadCount": 3 }`.
  ///
  /// Bentuknya berbeda dari §5.4 dan memang disengaja: `unreadCount` di sini
  /// adalah sisa setelah penandaan, tanpa rincian per kategori. Karena itu
  /// [byCategory] dibiarkan kosong alih-alih diisi tebakan — angka per kategori
  /// yang salah lebih buruk daripada angka yang belum ada, dan penyegaran
  /// berikutnya akan mengisinya dengan benar.
  factory NotificationUnreadCountModel.fromMarkAllReadJson(
    Map<String, dynamic> json,
  ) {
    return NotificationUnreadCountModel(
      total: _toInt(json['unreadCount']) ?? 0,
    );
  }

  static int? _toInt(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '');
  }
}
