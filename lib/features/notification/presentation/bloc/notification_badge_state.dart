import 'package:equatable/equatable.dart';

import '../../domain/entities/notification_category.dart';
import '../../domain/entities/notification_unread_count.dart';

/// Keadaan lencana lonceng.
///
/// Tidak ada keadaan galat: kegagalan menyegarkan lencana bukan hal yang bisa
/// ditindak pengguna, dan angka terakhir tetap lebih berguna daripada lencana
/// yang hilang.
class NotificationBadgeState extends Equatable {
  final NotificationUnreadCount unreadCount;

  const NotificationBadgeState({
    this.unreadCount = NotificationUnreadCount.empty,
  });

  int get total => unreadCount.total;

  bool get hasUnread => total > 0;

  int of(NotificationCategory category) => unreadCount.of(category);

  NotificationBadgeState copyWith({NotificationUnreadCount? unreadCount}) {
    return NotificationBadgeState(unreadCount: unreadCount ?? this.unreadCount);
  }

  @override
  List<Object?> get props => [unreadCount];
}
