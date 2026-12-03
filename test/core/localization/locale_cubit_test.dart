import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:qurafy_app/core/localization/app_language.dart';
import 'package:qurafy_app/core/localization/locale_cubit.dart';
import 'package:qurafy_app/core/storage/qurafy_preference_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<QurafyPreferenceStore> _store([
  Map<String, Object> values = const {},
]) async {
  SharedPreferences.setMockInitialValues(values);
  return QurafyPreferenceStore(await SharedPreferences.getInstance());
}

void main() {
  group('AppLanguage.fromCode', () {
    test('maps known codes', () {
      expect(AppLanguage.fromCode('en'), AppLanguage.en);
      expect(AppLanguage.fromCode('id'), AppLanguage.id);
    });

    test('falls back to English for null or unknown codes', () {
      expect(AppLanguage.fromCode(null), AppLanguage.en);
      expect(AppLanguage.fromCode('fr'), AppLanguage.en);
    });
  });

  group('LocaleCubit', () {
    test('defaults to English when nothing is stored', () async {
      final cubit = LocaleCubit(await _store());
      expect(cubit.state, AppLanguage.en);
      expect(Intl.defaultLocale, 'en_US');
    });

    test('restores the stored language', () async {
      final cubit = LocaleCubit(await _store({LocaleCubit.storageKey: 'id'}));
      expect(cubit.state, AppLanguage.id);
    });

    test('falls back to English for a corrupt stored value', () async {
      final cubit = LocaleCubit(await _store({LocaleCubit.storageKey: 42}));
      expect(cubit.state, AppLanguage.en);
    });

    test('adoptServerLanguage dipakai saat belum ada pilihan lokal', () async {
      final store = await _store();
      final cubit = LocaleCubit(store);

      await cubit.adoptServerLanguage('id');

      expect(cubit.state, AppLanguage.id);
      expect(store.read<String>(LocaleCubit.storageKey), 'id');
      expect(cubit.hasStoredChoice, isTrue);
    });

    test('pilihan lokal menang dan language null diabaikan', () async {
      final store = await _store({LocaleCubit.storageKey: 'en'});
      final cubit = LocaleCubit(store);

      await cubit.adoptServerLanguage('id');
      expect(cubit.state, AppLanguage.en);

      final empty = LocaleCubit(await _store());
      await empty.adoptServerLanguage(null);
      expect(empty.state, AppLanguage.en);
      expect(empty.hasStoredChoice, isFalse);
    });

    test('setLanguage emits, persists, and updates Intl locale', () async {
      final store = await _store();
      final cubit = LocaleCubit(store);

      await cubit.setLanguage(AppLanguage.id);

      expect(cubit.state, AppLanguage.id);
      expect(store.read<String>(LocaleCubit.storageKey), 'id');
      expect(Intl.defaultLocale, 'id_ID');
      expect(LocaleCubit(store).state, AppLanguage.id);
    });
  });
}
