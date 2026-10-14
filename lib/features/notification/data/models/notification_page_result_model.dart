import '../../domain/entities/notification_page_result.dart';
import 'notification_item_model.dart';

class NotificationPageResultModel extends NotificationPageResult {
  const NotificationPageResultModel({
    required super.items,
    required super.page,
    required super.limit,
    required super.totalItems,
    required super.totalPages,
    required super.hasNextPage,
  });

  /// `pagination` berada di samping `data`, bukan di dalamnya (§5.1), jadi
  /// pembacaannya memakai objek respons utuh.
  factory NotificationPageResultModel.fromJson(Map<String, dynamic> json) {
    final rawData = json['data'] as List<dynamic>? ?? [];
    final items = <NotificationItemModel>[];
    for (final entry in rawData) {
      if (entry is! Map<String, dynamic>) continue;
      final parsed = NotificationItemModel.tryFromJson(entry);
      if (parsed != null) items.add(parsed);
    }

    final pagination = json['pagination'] as Map<String, dynamic>? ?? {};

    return NotificationPageResultModel(
      items: items,
      page: _toInt(pagination['page']) ?? 1,
      limit: _toInt(pagination['limit']) ?? 10,
      totalItems: _toInt(pagination['totalItems']) ?? items.length,
      totalPages: _toInt(pagination['totalPages']) ?? 1,
      hasNextPage: pagination['hasNextPage'] as bool? ?? false,
    );
  }

  /// Nilai dikirim server sebagai bilangan bulat; toleransi terhadap angka
  /// berbentuk lain hanya untuk membaca, bukan untuk menebak field yang tidak
  /// ada di kontrak.
  static int? _toInt(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '');
  }
}
