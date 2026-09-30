import 'package:equatable/equatable.dart';

import 'notification_item.dart';

/// Hasil terpaginasikan `GET /api/v1/notifications` (§5.1).
///
/// Respons ini memuat `pagination` **di samping** `data`, bukan di dalamnya —
/// berbeda dari endpoint non-paginated.
class NotificationPageResult extends Equatable {
  final List<NotificationItem> items;
  final int page;
  final int limit;
  final int totalItems;
  final int totalPages;
  final bool hasNextPage;

  const NotificationPageResult({
    required this.items,
    required this.page,
    required this.limit,
    required this.totalItems,
    required this.totalPages,
    required this.hasNextPage,
  });

  @override
  List<Object?> get props => [
    items,
    page,
    limit,
    totalItems,
    totalPages,
    hasNextPage,
  ];
}
