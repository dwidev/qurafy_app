import 'package:equatable/equatable.dart';

import 'notification_category.dart';
import 'notification_target.dart';

/// Satu baris pusat pemberitahuan (`docs/api-contract.md` §5.1).
///
/// [title] dan [body] dibekukan server saat barisnya lahir, jadi riwayat tidak
/// pernah berubah kalimatnya ketika katalog teks diperbarui. Aplikasi
/// menampilkannya apa adanya dan tidak pernah menyusun ulang kalimatnya.
class NotificationItem extends Equatable {
  final String id;
  final NotificationCategory category;

  /// Kosakata jenis milik server (`daily`, `khatam_completed`, `daily_verse`,
  /// dan seterusnya). Ia dibiarkan berupa teks, bukan enum: jenis baru tidak
  /// boleh membuat baris lama gagal dibaca, dan tidak satu pun perilaku
  /// aplikasi bergantung padanya.
  final String kind;

  final String title;
  final String body;

  /// Peta `data` yang sama dengan yang dibawa push (§5.7), sehingga tautan
  /// dalam aplikasi untuk daftar dan untuk ketukan notifikasi adalah kode yang
  /// sama.
  final Map<String, dynamic> payload;

  final bool isRead;
  final DateTime createdAt;
  final DateTime? readAt;

  const NotificationItem({
    required this.id,
    required this.category,
    required this.kind,
    required this.title,
    required this.body,
    required this.createdAt,
    this.payload = const {},
    this.isRead = false,
    this.readAt,
  });

  /// Tujuan navigasi, diturunkan dari [payload] (`docs/notifications.md`
  /// §4.3). Null berarti pemberitahuan ini tidak membuka apa pun — lebih baik
  /// kartunya diam daripada membuka layar yang tidak berhubungan.
  NotificationTarget? get target =>
      NotificationTarget.fromPayload(category, payload);

  NotificationItem copyWith({
    String? id,
    NotificationCategory? category,
    String? kind,
    String? title,
    String? body,
    Map<String, dynamic>? payload,
    bool? isRead,
    DateTime? createdAt,
    DateTime? readAt,
  }) {
    return NotificationItem(
      id: id ?? this.id,
      category: category ?? this.category,
      kind: kind ?? this.kind,
      title: title ?? this.title,
      body: body ?? this.body,
      payload: payload ?? this.payload,
      isRead: isRead ?? this.isRead,
      createdAt: createdAt ?? this.createdAt,
      readAt: readAt ?? this.readAt,
    );
  }

  @override
  List<Object?> get props => [
    id,
    category,
    kind,
    title,
    body,
    payload,
    isRead,
    createdAt,
    readAt,
  ];
}
