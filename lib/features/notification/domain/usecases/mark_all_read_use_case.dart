import 'package:equatable/equatable.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../entities/notification_category.dart';
import '../entities/notification_unread_count.dart';
import '../repositories/notification_repository.dart';

class MarkAllReadParams extends Equatable {
  /// Null berarti seluruh kategori.
  final NotificationCategory? category;

  const MarkAllReadParams({this.category});

  @override
  List<Object?> get props => [category];
}

/// Endpoint-nya idempoten: pemanggilan kedua mengembalikan `updatedCount` nol
/// dan itu memang benar, bukan kegagalan.
@injectable
class MarkAllReadUseCase
    extends UseCase<NotificationUnreadCount, MarkAllReadParams> {
  final NotificationRepository _repository;

  const MarkAllReadUseCase(this._repository);

  @override
  Future<NotificationUnreadCount> processCall(MarkAllReadParams params) {
    return _repository.markAllRead(category: params.category);
  }
}
