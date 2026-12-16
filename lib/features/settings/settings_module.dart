import 'package:injectable/injectable.dart';

import 'domain/repositories/user_profile_reader.dart';
import 'presentation/cubit/user_profile_cubit.dart';

@module
abstract class SettingsModule {
  @lazySingleton
  UserProfileReader userProfileReader(UserProfileCubit cubit) => cubit;
}
