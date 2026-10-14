import 'package:equatable/equatable.dart';

import '../../domain/entities/notification_category.dart';

abstract class NotificationListEvent extends Equatable {
  const NotificationListEvent();

  @override
  List<Object?> get props => [];
}

/// Memuat halaman pertama. Dipakai juga untuk menyegarkan dan untuk berpindah
/// chip: keduanya mengganti isi daftar dari awal, bukan menambah.
class NotificationListLoadRequested extends NotificationListEvent {
  /// Null berarti seluruh kategori.
  final NotificationCategory? category;

  const NotificationListLoadRequested(this.category);

  @override
  List<Object?> get props => [category];
}

class NotificationListLoadMoreRequested extends NotificationListEvent {
  const NotificationListLoadMoreRequested();
}

class NotificationReadToggled extends NotificationListEvent {
  final String id;

  /// Kategori barisnya, ikut dikirim supaya lencana dapat disesuaikan tanpa
  /// permintaan lanjutan.
  final NotificationCategory category;

  final bool isRead;

  const NotificationReadToggled({
    required this.id,
    required this.category,
    this.isRead = true,
  });

  @override
  List<Object?> get props => [id, category, isRead];
}

class NotificationAllReadRequested extends NotificationListEvent {
  const NotificationAllReadRequested();
}

/// Membuang pesan kegagalan setelah ditampilkan, supaya pesan yang sama tidak
/// muncul lagi saat state berikutnya dibangun.
class NotificationClearFeedback extends NotificationListEvent {
  const NotificationClearFeedback();
}
