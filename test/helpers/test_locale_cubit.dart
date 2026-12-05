import 'package:mocktail/mocktail.dart';
import 'package:qurafy_app/core/localization/app_language.dart';
import 'package:qurafy_app/core/localization/locale_cubit.dart';

class MockLocaleCubit extends Mock implements LocaleCubit {}

/// LocaleCubit palsu untuk widget test yang membutuhkan bahasa aktif.
LocaleCubit buildTestLocaleCubit([AppLanguage language = AppLanguage.id]) {
  final cubit = MockLocaleCubit();
  when(() => cubit.state).thenReturn(language);
  when(() => cubit.stream).thenAnswer((_) => const Stream.empty());
  return cubit;
}
