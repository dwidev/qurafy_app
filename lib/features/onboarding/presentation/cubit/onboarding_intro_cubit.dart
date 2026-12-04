import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/storage/qurafy_preference_store.dart';

/// Status perkenalan pertama pemasangan.
///
/// Satu-satunya tempat yang membaca dan menulis flag `onboarding_intro_seen`.
/// Lapisan UI hanya mendengarkan state ([bool] = sudah dilihat) dan memanggil
/// [complete]; tidak ada halaman yang menyentuh [QurafyPreferenceStore].
@lazySingleton
class OnboardingIntroCubit extends Cubit<bool> {
  static const String seenKey = 'onboarding_intro_seen';

  final QurafyPreferenceStore _store;

  OnboardingIntroCubit(this._store)
    : super(_store.read<bool>(seenKey) ?? false);

  /// Tandai perkenalan selesai (dipanggil dari tombol Mulai maupun Lewati).
  Future<void> complete() async {
    if (state) return;
    emit(true);
    await _store.write<bool>(seenKey, true);
  }
}
