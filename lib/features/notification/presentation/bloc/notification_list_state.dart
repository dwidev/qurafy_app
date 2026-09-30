import 'package:equatable/equatable.dart';

import '../../domain/entities/notification_category.dart';
import '../../domain/entities/notification_item.dart';

abstract class NotificationListState extends Equatable {
  const NotificationListState();

  @override
  List<Object?> get props => [];
}

class NotificationListInitial extends NotificationListState {
  const NotificationListInitial();
}

class NotificationListLoading extends NotificationListState {
  final NotificationCategory? category;

  const NotificationListLoading(this.category);

  @override
  List<Object?> get props => [category];
}

class NotificationListError extends NotificationListState {
  final String message;
  final NotificationCategory? category;

  const NotificationListError(this.message, {this.category});

  @override
  List<Object?> get props => [message, category];
}

class NotificationListLoaded extends NotificationListState {
  final List<NotificationItem> items;

  /// Kategori yang sedang ditampilkan. Null berarti seluruh kategori.
  final NotificationCategory? category;

  final int currentPage;
  final bool hasNextPage;
  final bool isLoadingMore;

  /// Pesan kegagalan aksi terakhir, ditampilkan sekali lalu dibuang. Daftar
  /// yang sudah tampil tidak pernah dikosongkan karena satu aksi gagal.
  final String? actionError;

  const NotificationListLoaded({
    required this.items,
    this.category,
    this.currentPage = 1,
    this.hasNextPage = false,
    this.isLoadingMore = false,
    this.actionError,
  });

  bool get hasUnread => items.any((item) => !item.isRead);

  NotificationListLoaded copyWith({
    List<NotificationItem>? items,
    NotificationCategory? category,
    int? currentPage,
    bool? hasNextPage,
    bool? isLoadingMore,
    String? actionError,
    bool clearFeedback = false,
    bool clearCategory = false,
  }) {
    return NotificationListLoaded(
      items: items ?? this.items,
      category: clearCategory ? null : (category ?? this.category),
      currentPage: currentPage ?? this.currentPage,
      hasNextPage: hasNextPage ?? this.hasNextPage,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      actionError: clearFeedback ? null : (actionError ?? this.actionError),
    );
  }

  @override
  List<Object?> get props => [
    items,
    category,
    currentPage,
    hasNextPage,
    isLoadingMore,
    actionError,
  ];
}
