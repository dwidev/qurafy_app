import 'package:equatable/equatable.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../entities/notification_category.dart';
import '../entities/notification_page_result.dart';
import '../repositories/notification_repository.dart';

class GetNotificationsParams extends Equatable {
  /// Filter kategori. Null berarti seluruh kategori — penyaringan dikerjakan
  /// server, bukan di sisi aplikasi: menyaring lokal hanya benar untuk halaman
  /// yang sudah dimuat.
  final NotificationCategory? category;

  final int page;
  final int limit;

  const GetNotificationsParams({this.category, this.page = 1, this.limit = 10});

  @override
  List<Object?> get props => [category, page, limit];
}

@injectable
class GetNotificationsUseCase
    extends UseCase<NotificationPageResult, GetNotificationsParams> {
  final NotificationRepository _repository;

  const GetNotificationsUseCase(this._repository);

  @override
  Future<NotificationPageResult> processCall(GetNotificationsParams params) {
    return _repository.getNotifications(
      category: params.category,
      page: params.page,
      limit: params.limit,
    );
  }
}
