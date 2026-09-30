import '../../domain/entities/notification_category.dart';
import '../../domain/entities/notification_item.dart';

class NotificationItemModel extends NotificationItem {
  const NotificationItemModel({
    required super.id,
    required super.category,
    required super.kind,
    required super.title,
    required super.body,
    required super.createdAt,
    super.payload,
    super.isRead,
    super.readAt,
  });

  /// Mengembalikan null untuk kategori yang tidak dikenal, supaya kategori baru
  /// dari server tidak membuat seluruh halaman gagal dibaca.
  static NotificationItemModel? tryFromJson(Map<String, dynamic> json) {
    final category = NotificationCategory.tryParse(json['category'] as String?);
    if (category == null) return null;

    final rawPayload = json['payload'];

    return NotificationItemModel(
      id: json['id'] as String? ?? '',
      category: category,
      kind: json['kind'] as String? ?? '',
      title: json['title'] as String? ?? '',
      body: json['body'] as String? ?? '',
      payload: rawPayload is Map<String, dynamic> ? rawPayload : const {},
      isRead: json['isRead'] as bool? ?? false,
      createdAt: _toDate(json['createdAt']) ?? DateTime.now(),
      readAt: _toDate(json['readAt']),
    );
  }

  static DateTime? _toDate(Object? value) {
    if (value is! String || value.isEmpty) return null;
    return DateTime.tryParse(value);
  }
}
