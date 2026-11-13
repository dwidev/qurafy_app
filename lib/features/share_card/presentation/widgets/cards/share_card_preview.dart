import 'package:flutter/material.dart';

import '../../../../../core/extensions/context_extension.dart';
import '../../share_card_data.dart';
import '../share_card_gradient.dart';
import '../share_card_scope.dart';
import 'share_card_backdrop_image.dart';
import 'share_card_content.dart';

const Color _photoBlack = Color(0xFF0D0F10);
const Color _photoAccent = Color(0xFF4ADE80);
const Color _photoGlow = Color(0x8CFFFFFF);

const LinearGradient _photoScrim = LinearGradient(
  begin: Alignment.topCenter,
  end: Alignment.bottomCenter,
  colors: [Color(0x59000000), Color(0x1A000000), Color(0x8C000000)],
  stops: [0.0, 0.45, 1.0],
);

/// Bingkai kartu bagikan. Rasio aktif ([ratio]) menentukan kanvas tempat
/// template disusun, lalu seluruh kanvas diskalakan ke ruang yang tersedia —
/// siap dirender 1080 px di sisi terpanjang.
///
/// Latar foto ([backdrop]) digambar sebagai lapisan tersendiri di bawah tema
/// kartu, bukan di dalam template. Saat foto aktif, token warna diganti versi
/// "di atas foto" (permukaan transparan, tinta putih) supaya semua gaya tetap
/// terbaca tanpa menduplikasi logika warna di tiap template.
class ShareCardPreview extends StatelessWidget {
  final ShareCardStyle style;
  final ShareCardSubject subject;
  final ShareCardData data;
  final ShareCardBackdrop backdrop;
  final double backdropOpacity;

  /// Kekaburan foto latar, sigma blur dalam piksel kanvas. `0` = tajam.
  final double backdropBlur;

  /// Kepekatan lapisan gradasi saat foto latar aktif. Tanpa foto, gradasi
  /// tetap penuh karena ia satu-satunya latar.
  final double gradientOpacity;

  /// Kekuatan efek cahaya (gradasi radial putih) di atas latar. `0` = mati.
  final double glow;
  final ShareCardRatio ratio;
  final ShareCardFont font;

  /// Warna huruf blok ayat & terjemahan. `null` = ikut palet gaya kartu.
  final Color? textColor;

  /// Susunan kartu saat subjeknya hasil tilawah.
  final ShareCardSessionStyle sessionStyle;

  /// Gradasi latar pilihan pengguna. Bisa dipakai di semua gaya.
  final ShareCardGradient? gradient;

  /// Elemen kartu yang bisa disembunyikan lewat alat Elemen.
  final bool showWatermark;
  final bool showSurahName;
  final bool showArabic;
  final bool showTranslation;
  final bool showPlan;
  final bool showDay;
  final bool showStreak;

  const ShareCardPreview({
    super.key,
    required this.style,
    required this.subject,
    this.data = kDemoShareCardVerse,
    this.backdrop = ShareCardBackdrop.none,
    this.backdropOpacity = 0.6,
    this.backdropBlur = 0.0,
    this.gradientOpacity = 0.5,
    this.glow = 0.0,
    this.ratio = ShareCardRatio.story,
    this.font = ShareCardFont.uthmanic,
    this.textColor,
    this.sessionStyle = ShareCardSessionStyle.ringkas,
    this.gradient,
    this.showWatermark = true,
    this.showSurahName = true,
    this.showArabic = true,
    this.showTranslation = true,
    this.showPlan = true,
    this.showDay = true,
    this.showStreak = true,
  });

  @override
  Widget build(BuildContext context) {
    final hasBackdrop = backdrop.asset != null;
    final hasGradient = gradient != null;
    final gradientIsDark =
        gradient != null && shareCardGradientUsesDarkInk(gradient!);
    final colors = hasBackdrop
        ? _photoColors(QurafyColors.light)
        : hasGradient
        ? _transparentSurfaceColors(QurafyColors.light, dark: gradientIsDark)
        : QurafyColors.light;
    final typography = QurafyTypography.standard.copyWith(
      arabic: QurafyTypography.getArabicTextStyle(fontFamilyKey: font.key),
    );
    final contentColor = textColor;

    return AspectRatio(
      aspectRatio: ratio.aspectRatio,
      child: FittedBox(
        fit: BoxFit.fill,
        child: SizedBox(
          width: ratio.baseWidth,
          height: ratio.baseHeight,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(18.0),
            child: Stack(
              fit: StackFit.expand,
              children: [
                const ColoredBox(color: _photoBlack),
                if (hasBackdrop)
                  Opacity(
                    opacity: backdropOpacity.clamp(0.15, 1.0),
                    child: ShareCardBackdropImage(
                      asset: backdrop.asset!,
                      blur: backdropBlur,
                    ),
                  ),
                if (hasBackdrop)
                  const DecoratedBox(
                    decoration: BoxDecoration(gradient: _photoScrim),
                  ),
                if (hasGradient)
                  Opacity(
                    opacity: hasBackdrop
                        ? gradientOpacity.clamp(0.0, 1.0)
                        : 1.0,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topRight,
                          end: Alignment.bottomLeft,
                          colors: shareCardGradientColors(
                            gradient!,
                            QurafyColors.light,
                          ),
                        ),
                      ),
                    ),
                  ),
                if (glow > 0.01)
                  Opacity(
                    opacity: glow.clamp(0.0, 1.0),
                    child: const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: RadialGradient(
                          center: Alignment(0.35, -0.7),
                          radius: 1.05,
                          colors: [_photoGlow, Color(0x00FFFFFF)],
                          stops: [0.0, 1.0],
                        ),
                      ),
                    ),
                  ),
                Theme(
                  data: Theme.of(context)
                      .copyWith(extensions: [colors, typography]),
                  child: ShareCardCanvasScope(
                    height: ratio.baseHeight,
                    contentColor: contentColor,
                    showWatermark: showWatermark,
                    showSurahName: showSurahName,
                    showArabic: showArabic,
                    showTranslation: showTranslation,
                    showPlan: showPlan,
                    showDay: showDay,
                    showStreak: showStreak,
                    child: Builder(
                      builder: (inner) {
                        final darkBackdrop =
                            hasBackdrop || (hasGradient && gradientIsDark);
                        final current = switch (data) {
                          final ShareCardVerseData verse =>
                            verse.withArabicText(font.arabicTextFor(verse)),
                          final ShareCardSessionData session => session,
                        };

                        return ShareCardContent(
                          data: current,
                          style: style,
                          sessionStyle: sessionStyle,
                          subject: subject,
                          ratio: ratio,
                          hasBackdrop: hasBackdrop,
                          darkBackdrop: darkBackdrop,
                          hasGradient: hasGradient,
                        );
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Latar gradasi memakai permukaan transparan supaya gradasinya terlihat,
/// dengan tinta putih untuk gradasi gelap dan tinta normal untuk yang lembut.
QurafyColors _transparentSurfaceColors(
  QurafyColors base, {
  required bool dark,
}) {
  final transparent = dark ? _photoColors(base) : base;
  return transparent.copyWith(
    paper: Colors.transparent,
    surface: Colors.transparent,
    planSurfaceStart: Colors.transparent,
    planSurfaceEnd: Colors.transparent,
    accentDeep: dark ? Colors.transparent : base.accentDeep,
  );
}

QurafyColors _photoColors(QurafyColors base) {
  final white = Colors.white;
  return base.copyWith(
    paper: Colors.transparent,
    surface: Colors.transparent,
    edge: white.withValues(alpha: 0.26),
    edgeSoft: white.withValues(alpha: 0.13),
    ink: white,
    body: white.withValues(alpha: 0.88),
    muted: white.withValues(alpha: 0.68),
    faint: white.withValues(alpha: 0.48),
    accent: _photoAccent,
    accentSoft: white.withValues(alpha: 0.14),
    accentFaint: white.withValues(alpha: 0.09),
    accentDeep: Colors.transparent,
    planSurfaceStart: Colors.transparent,
    planSurfaceEnd: Colors.transparent,
    planSurfaceBorder: white.withValues(alpha: 0.20),
  );
}
