import 'package:equatable/equatable.dart';

/// Jenis peristiwa pada riwayat langganan dari
/// `GET /api/v1/me/subscriptions/history`.
enum SubscriptionHistoryType {
  purchase,
  renewal,
  grace,
  cancelled,
  expired,
  refunded,
  revoked,
  current,

  /// Jenis yang belum dikenal app; tetap ditampilkan sebagai aktivitas
  /// langganan daripada hilang diam-diam saat server menambah jenis baru.
  unknown,
}

/// Satu peristiwa riwayat langganan.
///
/// Tanpa nominal: layar hanya menampilkan jenis, paket, waktu, dan lingkungan
/// (sandbox). Uang tetap urusan Google Play.
class SubscriptionHistoryEntry extends Equatable {
  final SubscriptionHistoryType type;
  final String productId;
  final DateTime occurredAt;
  final String? environment;

  const SubscriptionHistoryEntry({
    required this.type,
    required this.productId,
    required this.occurredAt,
    this.environment,
  });

  bool get isSandbox => environment == 'sandbox';

  @override
  List<Object?> get props => [type, productId, occurredAt, environment];
}
