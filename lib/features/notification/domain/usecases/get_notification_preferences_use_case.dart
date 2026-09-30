import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../entities/notification_preferences.dart';
import '../repositories/notification_repository.dart';

@injectable
class GetNotificationPreferencesUseCase
    extends UseCase<NotificationPreferences, NoParams> {
  final NotificationRepository _repository;

  const GetNotificationPreferencesUseCase(this._repository);

  @override
  Future<NotificationPreferences> processCall(NoParams params) {
    return _repository.getPreferences();
  }
}
