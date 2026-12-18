import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qurafy_app/core/constants/storage_keys.dart';
import 'package:qurafy_app/core/storage/secure_storage_service.dart';
import 'package:qurafy_app/features/auth/data/datasources/auth_local_data_source.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MockSecureStorageService extends Mock implements SecureStorageService {}

void main() {
  late MockSecureStorageService secureStorage;
  late SharedPreferences prefs;
  late AuthLocalDataSourceImpl dataSource;

  setUp(() async {
    SharedPreferences.setMockInitialValues({
      StorageKeys.userProfile: '{"id":"user-a"}',
      StorageKeys.focusSession: '{"kind":"physical","key":"session-a"}',
      StorageKeys.zikirSession: '{"count":33}',
      StorageKeys.playbackHistory: '[{"surah":1}]',
      StorageKeys.appTheme: 'dark',
    });
    prefs = await SharedPreferences.getInstance();
    secureStorage = MockSecureStorageService();
    when(() => secureStorage.clearTokens()).thenAnswer((_) async {});
    dataSource = AuthLocalDataSourceImpl(secureStorage, prefs);
  });

  test(
    'logout clears reading draft, zikir, playback history, and profile',
    () async {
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
}
