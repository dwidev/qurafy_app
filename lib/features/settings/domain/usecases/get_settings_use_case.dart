import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../entities/user_settings.dart';
import '../repositories/settings_repository.dart';

@injectable
class GetSettingsUseCase extends UseCase<UserSettings, NoParams> {
  final SettingsRepository _repository;

  const GetSettingsUseCase(this._repository);

  @override
  Future<UserSettings> processCall(NoParams params) {
    return _repository.getSettings();
  }
}
