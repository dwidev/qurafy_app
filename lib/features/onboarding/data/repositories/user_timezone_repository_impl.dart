import 'package:injectable/injectable.dart';

import '../../domain/entities/user_timezone.dart';
import '../../domain/repositories/user_timezone_repository.dart';
import '../datasources/user_timezone_remote_data_source.dart';

@LazySingleton(as: UserTimezoneRepository)
class UserTimezoneRepositoryImpl implements UserTimezoneRepository {
  final UserTimezoneRemoteDataSource _remoteDataSource;

  const UserTimezoneRepositoryImpl(this._remoteDataSource);

  @override
  Future<UserTimezone> getTimezone() {
    return _remoteDataSource.getTimezone();
  }

  @override
  Future<UserTimezone> updateTimezone(String timezone) {
    return _remoteDataSource.updateTimezone(timezone);
  }
}
