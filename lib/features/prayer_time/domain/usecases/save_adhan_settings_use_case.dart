import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../entities/adhan_settings.dart';
import '../repositories/adhan_settings_repository.dart';

@injectable
class SaveAdhanSettingsUseCase extends UseCase<void, AdhanSettings> {
  final AdhanSettingsRepository _repository;

  const SaveAdhanSettingsUseCase(this._repository);

  @override
  Future<void> processCall(AdhanSettings params) {
    return _repository.saveSettings(params);
  }
}
