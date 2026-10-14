import 'package:equatable/equatable.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/usecase/usecase.dart';
import '../../domain/entities/user_timezone.dart';
import '../../domain/repositories/user_timezone_repository.dart';

class UpdateUserTimezoneParams extends Equatable {
  final String timezone;

  const UpdateUserTimezoneParams(this.timezone);

  @override
  List<Object?> get props => [timezone];
}

/// Menyimpan zona waktu pengguna ke server (`PUT /api/v1/me/timezone`).
@injectable
class UpdateUserTimezoneUseCase
    extends UseCase<UserTimezone, UpdateUserTimezoneParams> {
  final UserTimezoneRepository _repository;

  const UpdateUserTimezoneUseCase(this._repository);

  @override
  Future<UserTimezone> processCall(UpdateUserTimezoneParams params) {
    return _repository.updateTimezone(params.timezone);
  }
}
