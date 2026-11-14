import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';

import '../../domain/enums/share_card_backdrop.dart';
import '../../domain/enums/share_card_corners.dart';
import '../../domain/enums/share_card_font.dart';
import '../../domain/enums/share_card_gradient_option.dart';
import '../../domain/enums/share_card_ratio.dart';

/// Setelan tampilan kartu bagikan yang dipilih lewat alat di bar bawah.
///
/// Dimiliki [ShareCardToolSettingsCubit] sehingga halaman dan pratinjau tidak perlu
/// saling mengoper belasan argumen. Nilai di sini murni pilihan tampilan —
/// posisi panel dan tinggi sheet tetap urusan halaman.
class ShareCardToolSettings extends Equatable {
  final ShareCardRatio ratio;
  final ShareCardFont font;

  /// Bentuk sudut kartu — ikut menentukan hasil ekspor PNG.
  final ShareCardCorners corners;

  /// Tanpa latar sama sekali: foto, gradasi, dan permukaan kartu tidak
  /// digambar, jadi PNG yang diekspor hanya berisi komponennya.
  final bool transparent;

  /// Pengali ukuran huruf blok ayat & terjemahan. Teks panjang tetap dikecilkan
  /// otomatis sampai muat, jadi nilai besar tidak memotong isi.
  final double fontScale;

  /// Warna huruf blok ayat & terjemahan. `null` = ikut palet gaya kartu.
  final Color? textColor;

  final ShareCardBackdrop backdrop;
  final double backdropOpacity;
  final double backdropBlur;
  final ShareCardGradient? gradient;
  final double gradientOpacity;
  final double glow;

  /// Halaman gaya yang sedang dilihat di pratinjau.
  final int styleIndex;

  final bool showWatermark;
  final bool showSurahName;
  final bool showArabic;
  final bool showTranslation;
  final bool showPlan;
  final bool showDay;
  final bool showStreak;

  const ShareCardToolSettings({
    this.ratio = ShareCardRatio.story,
    this.font = ShareCardFont.uthmanic,
    this.corners = ShareCardCorners.rounded,
    this.transparent = false,
    this.fontScale = 1.0,
    this.textColor,
    this.backdrop = ShareCardBackdrop.none,
    this.backdropOpacity = 0.55,
    this.backdropBlur = 0.0,
    this.gradient,
    this.gradientOpacity = 0.5,
    this.glow = 0.0,
    this.styleIndex = 0,
    this.showWatermark = true,
    this.showSurahName = true,
    this.showArabic = true,
    this.showTranslation = true,
    this.showPlan = true,
    this.showDay = true,
    this.showStreak = true,
  });

  ShareCardToolSettings copyWith({
    ShareCardRatio? ratio,
    ShareCardFont? font,
    ShareCardCorners? corners,
    bool? transparent,
    double? fontScale,
    Color? textColor,
    ShareCardBackdrop? backdrop,
    double? backdropOpacity,
    double? backdropBlur,
    ShareCardGradient? gradient,
    double? gradientOpacity,
    double? glow,
    int? styleIndex,
    bool? showWatermark,
    bool? showSurahName,
    bool? showArabic,
    bool? showTranslation,
    bool? showPlan,
    bool? showDay,
    bool? showStreak,
    bool clearTextColor = false,
    bool clearGradient = false,
  }) => ShareCardToolSettings(
    ratio: ratio ?? this.ratio,
    font: font ?? this.font,
    corners: corners ?? this.corners,
    transparent: transparent ?? this.transparent,
    fontScale: fontScale ?? this.fontScale,
    textColor: clearTextColor ? null : textColor ?? this.textColor,
    backdrop: backdrop ?? this.backdrop,
    backdropOpacity: backdropOpacity ?? this.backdropOpacity,
    backdropBlur: backdropBlur ?? this.backdropBlur,
    gradient: clearGradient ? null : gradient ?? this.gradient,
    gradientOpacity: gradientOpacity ?? this.gradientOpacity,
    glow: glow ?? this.glow,
    styleIndex: styleIndex ?? this.styleIndex,
    showWatermark: showWatermark ?? this.showWatermark,
    showSurahName: showSurahName ?? this.showSurahName,
    showArabic: showArabic ?? this.showArabic,
    showTranslation: showTranslation ?? this.showTranslation,
    showPlan: showPlan ?? this.showPlan,
    showDay: showDay ?? this.showDay,
    showStreak: showStreak ?? this.showStreak,
  );

  @override
  List<Object?> get props => [
    ratio,
    font,
    corners,
    transparent,
    fontScale,
    textColor,
    backdrop,
    backdropOpacity,
    backdropBlur,
    gradient,
    gradientOpacity,
    glow,
    styleIndex,
    showWatermark,
    showSurahName,
    showArabic,
    showTranslation,
    showPlan,
    showDay,
    showStreak,
  ];
}
