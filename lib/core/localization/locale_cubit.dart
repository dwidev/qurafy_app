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

  /// Apakah pengguna pernah memilih bahasa di perangkat ini.
  ///
  /// Pilihan lokal selalu menang atas nilai server; server hanya dipakai
  /// sebagai nilai awal saat perangkat belum punya pilihan sendiri.
  bool get hasStoredChoice => _store.read<String>(storageKey) != null;

  /// Terapkan bahasa dari server bila perangkat belum pernah memilih.
  ///
  /// Dipanggil setelah `GET /settings` berhasil. Nilai `null` (backend lama
  /// belum mengirim `language`) diabaikan tanpa mengubah apa pun.
  Future<void> adoptServerLanguage(String? code) async {
    if (code == null || hasStoredChoice) return;

    final language = AppLanguage.fromServerCode(code);
    Intl.defaultLocale = language.intlLocale;
    emit(language);
    await _store.write<String>(storageKey, language.code);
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
