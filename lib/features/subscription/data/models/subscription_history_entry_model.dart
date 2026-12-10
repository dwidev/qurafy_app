import '../../domain/entities/subscription_history_entry.dart';

class SubscriptionHistoryEntryModel extends SubscriptionHistoryEntry {
  const SubscriptionHistoryEntryModel({
    required super.type,
    required super.productId,
    required super.occurredAt,
    super.environment,
  });

  /// Membaca satu elemen `entries[]`.
  ///
  /// Mengembalikan `null` bila `occurredAt` tidak bisa diurai: baris tanpa
  /// waktu tidak bisa diurutkan dan lebih baik tidak ditampilkan.
  static SubscriptionHistoryEntryModel? tryFromJson(Map<String, dynamic> json) {
    final occurredAt = DateTime.tryParse((json['occurredAt'] as String?) ?? '');
    if (occurredAt == null) return null;

    return SubscriptionHistoryEntryModel(
      type: _parseType(json['type'] as String?),
      productId: (json['productId'] as String?) ?? '',
      occurredAt: occurredAt,
      environment: json['environment'] as String?,
    );
  }

  static SubscriptionHistoryType _parseType(String? raw) => switch (raw) {
    'purchase' => SubscriptionHistoryType.purchase,
    'renewal' => SubscriptionHistoryType.renewal,
    'grace' => SubscriptionHistoryType.grace,
    'cancelled' => SubscriptionHistoryType.cancelled,
    'expired' => SubscriptionHistoryType.expired,
    'refunded' => SubscriptionHistoryType.refunded,
    'revoked' => SubscriptionHistoryType.revoked,
    'current' => SubscriptionHistoryType.current,
    _ => SubscriptionHistoryType.unknown,
  };
}
