// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format width=80

// **************************************************************************
// InjectableConfigGenerator
// **************************************************************************

// ignore_for_file: type=lint
// coverage:ignore-file

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'package:dio/dio.dart' as _i361;
import 'package:firebase_auth/firebase_auth.dart' as _i59;
import 'package:flutter_secure_storage/flutter_secure_storage.dart' as _i558;
import 'package:get_it/get_it.dart' as _i174;
import 'package:google_sign_in/google_sign_in.dart' as _i116;
import 'package:injectable/injectable.dart' as _i526;
import 'package:shared_preferences/shared_preferences.dart' as _i460;

import '../../features/auth/data/datasources/auth_local_data_source.dart'
    as _i852;
import '../../features/auth/data/datasources/auth_remote_data_source.dart'
    as _i107;
import '../../features/auth/data/datasources/firebase_auth_remote_data_source.dart'
    as _i692;
import '../../features/auth/data/repositories/auth_repository_impl.dart'
    as _i153;
import '../../features/auth/domain/repositories/auth_repository.dart' as _i787;
import '../../features/auth/domain/usecases/check_auth_status_use_case.dart'
    as _i489;
import '../../features/auth/domain/usecases/get_current_user_use_case.dart'
    as _i75;
import '../../features/auth/domain/usecases/logout_use_case.dart' as _i711;
import '../../features/auth/domain/usecases/sign_in_with_google_use_case.dart'
    as _i1014;
import '../../features/auth/presentation/bloc/auth_bloc.dart' as _i797;
import '../../features/quran/data/datasources/quran_remote_data_source.dart'
    as _i704;
import '../../features/quran/data/repositories/quran_repository_impl.dart'
    as _i82;
import '../../features/quran/domain/repositories/quran_repository.dart'
    as _i498;
import '../../features/quran/domain/usecases/get_chapter_verses_use_case.dart'
    as _i387;
import '../../features/quran/domain/usecases/get_chapters_use_case.dart'
    as _i658;
import '../../features/quran/domain/usecases/get_juz_list_use_case.dart'
    as _i708;
import '../../features/quran/domain/usecases/get_juz_verses_use_case.dart'
    as _i484;
import '../../features/quran/domain/usecases/get_schedule_verses_use_case.dart'
    as _i1018;
import '../../features/quran/presentation/bloc/reader/reader_bloc.dart'
    as _i136;
import '../../features/quran/presentation/bloc/surah_list/surah_list_bloc.dart'
    as _i930;
import '../monitoring/alice_service.dart' as _i630;
import '../network/dio_client.dart' as _i667;
import '../storage/secure_storage_service.dart' as _i666;
import 'register_module.dart' as _i291;

extension GetItInjectableX on _i174.GetIt {
  // initializes the registration of main-scope dependencies inside of GetIt
  Future<_i174.GetIt> init({
    String? environment,
    _i526.EnvironmentFilter? environmentFilter,
  }) async {
    final gh = _i526.GetItHelper(this, environment, environmentFilter);
    final registerModule = _$RegisterModule();
    await gh.factoryAsync<_i460.SharedPreferences>(
      () => registerModule.sharedPreferences,
      preResolve: true,
    );
    gh.lazySingleton<_i361.Dio>(() => registerModule.dio);
    gh.lazySingleton<_i558.FlutterSecureStorage>(
      () => registerModule.secureStorage,
    );
    gh.lazySingleton<_i59.FirebaseAuth>(() => registerModule.firebaseAuth);
    gh.lazySingleton<_i116.GoogleSignIn>(() => registerModule.googleSignIn);
    gh.lazySingleton<_i630.AliceService>(() => _i630.AliceService());
    gh.lazySingleton<_i692.FirebaseAuthRemoteDataSource>(
      () => _i692.FirebaseAuthRemoteDataSourceImpl(
        gh<_i59.FirebaseAuth>(),
        gh<_i116.GoogleSignIn>(),
      ),
    );
    gh.lazySingleton<_i666.SecureStorageService>(
      () => _i666.SecureStorageService(gh<_i558.FlutterSecureStorage>()),
    );
    gh.lazySingleton<_i667.DioClient>(
      () => _i667.DioClient(
        gh<_i361.Dio>(),
        gh<_i666.SecureStorageService>(),
        gh<_i630.AliceService>(),
      ),
    );
    gh.lazySingleton<_i107.AuthRemoteDataSource>(
      () => _i107.AuthRemoteDataSourceImpl(gh<_i667.DioClient>()),
    );
    gh.lazySingleton<_i852.AuthLocalDataSource>(
      () => _i852.AuthLocalDataSourceImpl(
        gh<_i666.SecureStorageService>(),
        gh<_i460.SharedPreferences>(),
      ),
    );
    gh.lazySingleton<_i787.AuthRepository>(
      () => _i153.AuthRepositoryImpl(
        gh<_i692.FirebaseAuthRemoteDataSource>(),
        gh<_i107.AuthRemoteDataSource>(),
        gh<_i852.AuthLocalDataSource>(),
      ),
    );
    gh.lazySingleton<_i704.QuranRemoteDataSource>(
      () => _i704.QuranRemoteDataSourceImpl(gh<_i667.DioClient>()),
    );
    gh.factory<_i489.CheckAuthStatusUseCase>(
      () => _i489.CheckAuthStatusUseCase(gh<_i787.AuthRepository>()),
    );
    gh.factory<_i75.GetCurrentUserUseCase>(
      () => _i75.GetCurrentUserUseCase(gh<_i787.AuthRepository>()),
    );
    gh.factory<_i711.LogoutUseCase>(
      () => _i711.LogoutUseCase(gh<_i787.AuthRepository>()),
    );
    gh.factory<_i1014.SignInWithGoogleUseCase>(
      () => _i1014.SignInWithGoogleUseCase(gh<_i787.AuthRepository>()),
    );
    gh.factory<_i797.AuthBloc>(
      () => _i797.AuthBloc(
        gh<_i489.CheckAuthStatusUseCase>(),
        gh<_i75.GetCurrentUserUseCase>(),
        gh<_i1014.SignInWithGoogleUseCase>(),
        gh<_i711.LogoutUseCase>(),
      ),
    );
    gh.lazySingleton<_i498.QuranRepository>(
      () => _i82.QuranRepositoryImpl(gh<_i704.QuranRemoteDataSource>()),
    );
    gh.factory<_i387.GetChapterVersesUseCase>(
      () => _i387.GetChapterVersesUseCase(gh<_i498.QuranRepository>()),
    );
    gh.factory<_i658.GetChaptersUseCase>(
      () => _i658.GetChaptersUseCase(gh<_i498.QuranRepository>()),
    );
    gh.factory<_i708.GetJuzListUseCase>(
      () => _i708.GetJuzListUseCase(gh<_i498.QuranRepository>()),
    );
    gh.factory<_i484.GetJuzVersesUseCase>(
      () => _i484.GetJuzVersesUseCase(gh<_i498.QuranRepository>()),
    );
    gh.factory<_i1018.GetScheduleVersesUseCase>(
      () => _i1018.GetScheduleVersesUseCase(gh<_i498.QuranRepository>()),
    );
    gh.factory<_i136.ReaderBloc>(
      () => _i136.ReaderBloc(
        gh<_i387.GetChapterVersesUseCase>(),
        gh<_i484.GetJuzVersesUseCase>(),
        gh<_i1018.GetScheduleVersesUseCase>(),
      ),
    );
    gh.factory<_i930.SurahListBloc>(
      () => _i930.SurahListBloc(
        gh<_i658.GetChaptersUseCase>(),
        gh<_i708.GetJuzListUseCase>(),
      ),
    );
    return this;
  }
}

class _$RegisterModule extends _i291.RegisterModule {}
