import 'package:injectable/injectable.dart';

import 'domain/repositories/haid_status_reader.dart';
import 'presentation/bloc/haid_cubit.dart';

@module
abstract class HaidModule {
  @lazySingleton
  HaidStatusReader haidStatusReader(HaidCubit cubit) => cubit;
}
