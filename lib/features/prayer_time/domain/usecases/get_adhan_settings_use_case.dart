import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../entities/adhan_settings.dart';
import '../repositories/adhan_settings_repository.dart';

@injectable
class GetAdhanSettingsUseCase extends UseCase<AdhanSettings, NoParams> {
  final AdhanSettingsRepository _repository;

  const GetAdhanSettingsUseCase(this._repository);

  @override
  Future<AdhanSettings> processCall(NoParams params) {
    return _repository.getSettings();
  }
}
