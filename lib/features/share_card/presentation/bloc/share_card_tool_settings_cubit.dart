import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../domain/enums/share_card_backdrop.dart';
import '../../domain/enums/share_card_corners.dart';
import '../../domain/enums/share_card_font.dart';
import '../../domain/enums/share_card_gradient_option.dart';
import '../../domain/enums/share_card_ratio.dart';
import 'share_card_tool_settings_state.dart';

/// Sumber tunggal setelan tampilan kartu bagikan.
///
/// Dipakai bersama oleh layar kartu ayat dan kartu tilawah: halaman hanya
/// mengirim niat pengguna, pratinjau membaca hasilnya. Aturan kecil seperti
/// "ayat dan terjemahan tidak boleh hilang berdua" ikut di sini supaya tidak
/// tersebar di dua halaman.
@injectable
class ShareCardToolSettingsCubit extends Cubit<ShareCardToolSettings> {
  ShareCardToolSettingsCubit() : super(const ShareCardToolSettings());

  void setRatio(ShareCardRatio ratio) => emit(state.copyWith(ratio: ratio));

  void setFont(ShareCardFont font) => emit(state.copyWith(font: font));

  void setCorners(ShareCardCorners corners) =>
      emit(state.copyWith(corners: corners));

  void setTransparent({required bool transparent}) =>
      emit(state.copyWith(transparent: transparent));

  void setFontScale(double scale) => emit(state.copyWith(fontScale: scale));

  /// `null` mengembalikan warna huruf ke palet gaya kartu.
  void setTextColor(Color? color) => emit(
    color == null
        ? state.copyWith(clearTextColor: true)
        : state.copyWith(textColor: color),
  );

  void setBackdrop(ShareCardBackdrop backdrop) =>
      emit(state.copyWith(backdrop: backdrop));

  void setBackdropOpacity(double value) =>
      emit(state.copyWith(backdropOpacity: value));

  void setBackdropBlur(double value) =>
      emit(state.copyWith(backdropBlur: value));

  void setGradient(ShareCardGradient? gradient) => emit(
    gradient == null
        ? state.copyWith(clearGradient: true)
        : state.copyWith(gradient: gradient),
  );

  void setGradientOpacity(double value) =>
      emit(state.copyWith(gradientOpacity: value));

  void setGlow(double value) => emit(state.copyWith(glow: value));

  void setStyleIndex(int index) => emit(state.copyWith(styleIndex: index));

  void setWatermark({required bool show}) =>
      emit(state.copyWith(showWatermark: show));

  void setSurahName({required bool show}) =>
      emit(state.copyWith(showSurahName: show));

  /// Menyembunyikan ayat otomatis memunculkan terjemahan, dan sebaliknya —
  /// kartu tidak boleh kosong dari keduanya.
  void setArabic({required bool show}) => emit(
    state.copyWith(showArabic: show, showTranslation: show ? null : true),
  );

  void setTranslation({required bool show}) => emit(
    state.copyWith(showTranslation: show, showArabic: show ? null : true),
  );

  void setPlan({required bool show}) => emit(state.copyWith(showPlan: show));

  void setDay({required bool show}) => emit(state.copyWith(showDay: show));

  void setStreak({required bool show}) =>
      emit(state.copyWith(showStreak: show));
}
