import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:intl/intl.dart';

import '../storage/qurafy_preference_store.dart';
import 'app_language.dart';

/// Bahasa antarmuka aktif.
///
/// Sengaja terpisah dari `SettingsBloc`: bahasa harus berlaku sejak splash dan
/// layar login (sebelum ada sesi), dan tidak ikut di-reset saat pengguna
/// keluar akun. Nilai awal dibaca sinkron dari [QurafyPreferenceStore]; bila
/// belum pernah dipilih, aplikasi memakai [AppLanguage.defaultLanguage].
@lazySingleton
class LocaleCubit extends Cubit<AppLanguage> {
  static const String storageKey = 'app_language';

  final QurafyPreferenceStore _store;

  LocaleCubit(this._store)
    : super(AppLanguage.fromCode(_store.read<String>(storageKey))) {
    Intl.defaultLocale = state.intlLocale;
  }

  /// Ganti bahasa, simpan pilihan, dan samakan locale default `intl`.
  /// Memilih bahasa yang sedang aktif tidak melakukan apa-apa.
  Future<void> setLanguage(AppLanguage language) async {
    if (language == state) return;
    Intl.defaultLocale = language.intlLocale;
    emit(language);
    await _store.write<String>(storageKey, language.code);
  }
}
