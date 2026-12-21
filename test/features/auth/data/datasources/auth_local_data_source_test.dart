import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qurafy_app/core/constants/storage_keys.dart';
import 'package:qurafy_app/core/network/error/exceptions.dart';
import 'package:qurafy_app/core/storage/secure_storage_service.dart';
import 'package:qurafy_app/features/auth/data/datasources/auth_local_data_source.dart';
import 'package:qurafy_app/features/auth/data/models/auth_token_model.dart';
import 'package:qurafy_app/features/auth/data/models/user_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MockSecureStorageService extends Mock implements SecureStorageService {}

class MockSharedPreferences extends Mock implements SharedPreferences {}

void main() {
  const token = AuthTokenModel(
    accessToken: 'access-secret',
    refreshToken: 'refresh-secret',
    expiresIn: 3600,
  );
  const user = UserModel(
    id: 'user-1',
    firebaseUid: 'fb-1',
    name: 'Pengguna Satu',
    email: 'user@example.com',
  );

  late MockSecureStorageService secureStorage;
  late SharedPreferences prefs;
  late AuthLocalDataSourceImpl dataSource;

  void stubSaveTokens(MockSecureStorageService storage) {
    when(
      () => storage.saveTokens(
        accessToken: any(named: 'accessToken'),
        refreshToken: any(named: 'refreshToken'),
        expiresIn: any(named: 'expiresIn'),
      ),
    ).thenAnswer((_) async {});
    when(() => storage.clearTokens()).thenAnswer((_) async {});
  }

  setUp(() async {
    SharedPreferences.setMockInitialValues({
      StorageKeys.focusSession: '{"kind":"physical","key":"session-a"}',
      StorageKeys.zikirSession: '{"count":33}',
      StorageKeys.playbackHistory: '[{"surah":1}]',
      StorageKeys.appTheme: 'dark',
    });
    prefs = await SharedPreferences.getInstance();
    secureStorage = MockSecureStorageService();
    stubSaveTokens(secureStorage);
    dataSource = AuthLocalDataSourceImpl(secureStorage, prefs);
  });

  test('saveAuthData menyimpan token dan profil', () async {
    await dataSource.saveAuthData(token: token, user: user);

    verify(
      () => secureStorage.saveTokens(
        accessToken: 'access-secret',
        refreshToken: 'refresh-secret',
        expiresIn: 3600,
      ),
    ).called(1);
    final saved = await dataSource.getCachedUser();
    expect(saved?.id, 'user-1');
    expect(saved?.email, 'user@example.com');
  });

  test('secure storage gagal sekali dipulihkan dengan hapus token lalu tulis ulang', () async {
    var calls = 0;
    when(
      () => secureStorage.saveTokens(
        accessToken: any(named: 'accessToken'),
        refreshToken: any(named: 'refreshToken'),
        expiresIn: any(named: 'expiresIn'),
      ),
    ).thenAnswer((_) async {
      calls++;
      if (calls == 1) {
        throw PlatformException(code: 'KEYSTORE_INVALID', message: 'rusak');
      }
    });

    await dataSource.saveAuthData(token: token, user: user);

    expect(calls, 2);
    verify(() => secureStorage.clearTokens()).called(1);
    expect((await dataSource.getCachedUser())?.id, 'user-1');
  });

  test('secure storage gagal terus melempar CacheException dengan sebab aman tanpa token', () async {
    var calls = 0;
    when(
      () => secureStorage.saveTokens(
        accessToken: any(named: 'accessToken'),
        refreshToken: any(named: 'refreshToken'),
        expiresIn: any(named: 'expiresIn'),
      ),
    ).thenAnswer((_) async {
      calls++;
      throw PlatformException(code: 'KEYSTORE_INVALID', message: 'rusak');
    });

    Object? caught;
    try {
      await dataSource.saveAuthData(token: token, user: user);
    } catch (error) {
      caught = error;
    }

    expect(caught, isA<CacheException>());
    final failure = caught! as CacheException;
    expect(failure.code, 'CACHE_ERROR');
    expect(failure.message, contains('secure_storage'));
    expect(failure.message, contains('KEYSTORE_INVALID'));
    expect(failure.message, isNot(contains('access-secret')));
    expect(failure.message, isNot(contains('refresh-secret')));
    expect(calls, 2);
    verify(() => secureStorage.clearTokens()).called(1);
    expect(await dataSource.getCachedUser(), isNull);
  });

  test('SharedPreferences melempar saat simpan profil: token di-rollback dan sebab asli dipetakan', () async {
    final mockPrefs = MockSharedPreferences();
    when(() => mockPrefs.setString(StorageKeys.userProfile, any()))
        .thenThrow(Exception('disk full'));
    when(() => mockPrefs.remove(any())).thenAnswer((_) async => true);
    final subject = AuthLocalDataSourceImpl(secureStorage, mockPrefs);

    Object? caught;
    try {
      await subject.saveAuthData(token: token, user: user);
    } catch (error) {
      caught = error;
    }

    expect(caught, isA<CacheException>());
    final failure = caught! as CacheException;
    expect(failure.message, contains('preferences'));
    expect(failure.message, contains('disk full'));
    expect(failure.message, isNot(contains('access-secret')));
    verify(() => secureStorage.clearTokens()).called(1);
  });

  test('SharedPreferences mengembalikan false saat simpan profil: token di-rollback', () async {
    final mockPrefs = MockSharedPreferences();
    when(() => mockPrefs.setString(StorageKeys.userProfile, any()))
        .thenAnswer((_) async => false);
    final subject = AuthLocalDataSourceImpl(secureStorage, mockPrefs);

    await expectLater(
      subject.saveAuthData(token: token, user: user),
      throwsA(
        isA<CacheException>()
            .having((e) => e.message, 'message', contains('preferences'))
            .having((e) => e.code, 'code', 'CACHE_ERROR'),
      ),
    );
    verify(() => secureStorage.clearTokens()).called(1);
  });

  test(
    'logout clears reading draft, zikir, playback history, and profile',
    () async {
      await prefs.setString(StorageKeys.userProfile, jsonEncode(user.toJson()));

      await dataSource.clearAuthData();

      verify(() => secureStorage.clearTokens()).called(1);
      expect(prefs.getString(StorageKeys.userProfile), isNull);
      expect(prefs.getString(StorageKeys.focusSession), isNull);
      expect(prefs.getString(StorageKeys.zikirSession), isNull);
      expect(prefs.getString(StorageKeys.playbackHistory), isNull);
      // Preferensi perangkat yang bukan sesi akun tetap dipertahankan.
      expect(prefs.getString(StorageKeys.appTheme), 'dark');
    },
  );

  test('clearAuthData tetap membersihkan prefs saat secure storage gagal dan memetakan sebab', () async {
    when(() => secureStorage.clearTokens()).thenAnswer((_) async {
      throw PlatformException(code: 'KEYSTORE_INVALID', message: 'rusak');
    });

    await expectLater(
      dataSource.clearAuthData(),
      throwsA(
        isA<CacheException>()
            .having((e) => e.code, 'code', 'CACHE_ERROR')
            .having(
              (e) => e.message,
              'message',
              allOf(contains('secure_storage'), contains('KEYSTORE_INVALID')),
            ),
      ),
    );
    expect(prefs.getString(StorageKeys.focusSession), isNull);
    expect(prefs.getString(StorageKeys.zikirSession), isNull);
    expect(prefs.getString(StorageKeys.playbackHistory), isNull);
  });
}
