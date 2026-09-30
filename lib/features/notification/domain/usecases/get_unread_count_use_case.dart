import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../entities/notification_unread_count.dart';
import '../repositories/notification_repository.dart';

/// Sumber lencana lonceng. Ia berdiri sendiri alih-alih menumpang pada daftar,
/// karena memaksanya lewat daftar berarti memuat satu halaman penuh beserta
/// seluruh isinya hanya untuk menggambar satu angka.
@injectable
class GetUnreadCountUseCase extends UseCase<NotificationUnreadCount, NoParams> {
  final NotificationRepository _repository;

  const GetUnreadCountUseCase(this._repository);

  @override
  Future<NotificationUnreadCount> processCall(NoParams params) {
    return _repository.getUnreadCount();
  }
}
