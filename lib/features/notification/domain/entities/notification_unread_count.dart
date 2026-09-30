import 'package:equatable/equatable.dart';

import 'notification_category.dart';

/// Jumlah pemberitahuan yang belum dibaca (`docs/api-contract.md` §5.4).
///
/// [byCategory] ikut dibawa karena layar menampilkan tiga tab dan butuh lencana
/// per tab, bukan hanya totalnya.
class NotificationUnreadCount extends Equatable {
  final int total;
  final Map<NotificationCategory, int> byCategory;

  const NotificationUnreadCount({this.total = 0, this.byCategory = const {}});

  static const NotificationUnreadCount empty = NotificationUnreadCount();

  int of(NotificationCategory category) => byCategory[category] ?? 0;

  NotificationUnreadCount copyWith({
    int? total,
    Map<NotificationCategory, int>? byCategory,
  }) {
    return NotificationUnreadCount(
      total: total ?? this.total,
      byCategory: byCategory ?? this.byCategory,
    );
  }

  @override
  List<Object?> get props => [total, byCategory];
}
