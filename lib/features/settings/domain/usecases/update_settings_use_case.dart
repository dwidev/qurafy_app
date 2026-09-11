import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../entities/user_settings.dart';
import '../repositories/settings_repository.dart';

@injectable
class UpdateSettingsUseCase extends UseCase<void, UserSettings> {
  final SettingsRepository _repository;

  const UpdateSettingsUseCase(this._repository);

  @override
  Future<void> processCall(UserSettings params) {
    return _repository.updateSettings(params);
  }
}
