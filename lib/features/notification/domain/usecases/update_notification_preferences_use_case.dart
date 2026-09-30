import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../entities/notification_preferences.dart';
import '../entities/notification_update.dart';
import '../repositories/notification_repository.dart';

@injectable
class UpdateNotificationPreferencesUseCase
    extends UseCase<NotificationPreferences, NotificationUpdate> {
  final NotificationRepository _repository;

  const UpdateNotificationPreferencesUseCase(this._repository);

  @override
  Future<NotificationPreferences> processCall(NotificationUpdate params) {
    return _repository.updatePreferences(params);
  }
}
