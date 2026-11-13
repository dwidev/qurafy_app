import 'package:flutter/material.dart';

import '../../../../../core/extensions/context_extension.dart';
import '../../share_card_data.dart';
import '../../bloc/share_card_tool_settings_state.dart';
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

  /// Setelan tampilan dari alat di bar bawah (rasio, font, latar, elemen).
  final ShareCardToolSettings settings;

  /// Susunan kartu saat subjeknya hasil tilawah.
  final ShareCardSessionStyle sessionStyle;

  const ShareCardPreview({
    super.key,
    required this.style,
    required this.subject,
    this.data = kDemoShareCardVerse,
    this.settings = const ShareCardToolSettings(),
    this.sessionStyle = ShareCardSessionStyle.ringkas,
  });

  @override
  Widget build(BuildContext context) {
    final settings = this.settings;
    final backdrop = settings.backdrop;
    final gradient = settings.gradient;
    final ratio = settings.ratio;
    final font = settings.font;
    final transparent = settings.transparent;
    final hasBackdrop = backdrop.asset != null && !transparent;
    final hasGradient = gradient != null && !transparent;
    final gradientIsDark =
        gradient != null && shareCardGradientUsesDarkInk(gradient);
    final colors = transparent
        ? _noBackgroundColors(QurafyColors.light)
        : hasBackdrop
        ? _photoColors(QurafyColors.light)
        : hasGradient
        ? _transparentSurfaceColors(QurafyColors.light, dark: gradientIsDark)
        : QurafyColors.light;
    final typography = QurafyTypography.standard.copyWith(
      arabic: QurafyTypography.getArabicTextStyle(fontFamilyKey: font.key),
    );
    final contentColor = settings.textColor;

    return AspectRatio(
      aspectRatio: ratio.aspectRatio,
      child: FittedBox(
        fit: BoxFit.fill,
        child: SizedBox(
          width: ratio.baseWidth,
          height: ratio.baseHeight,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(settings.corners.canvasRadius),
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (!transparent) const ColoredBox(color: _photoBlack),
                if (hasBackdrop)
                  Opacity(
                    opacity: settings.backdropOpacity.clamp(0.15, 1.0),
                    child: ShareCardBackdropImage(
                      asset: backdrop.asset!,
                      blur: settings.backdropBlur,
                    ),
                  ),
                if (hasBackdrop)
                  const DecoratedBox(
                    decoration: BoxDecoration(gradient: _photoScrim),
                  ),
                if (hasGradient)
                  Opacity(
                    opacity: hasBackdrop
                        ? settings.gradientOpacity.clamp(0.0, 1.0)
                        : 1.0,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topRight,
                          end: Alignment.bottomLeft,
                          colors: shareCardGradientColors(
                            gradient,
                            QurafyColors.light,
                          ),
                        ),
                      ),
                    ),
                  ),
                if (settings.glow > 0.01)
                  Opacity(
                    opacity: settings.glow.clamp(0.0, 1.0),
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
                    fontScale: settings.fontScale,
                    contentColor: contentColor,
                    showWatermark: settings.showWatermark,
                    showSurahName: settings.showSurahName,
                    showArabic: settings.showArabic,
                    showTranslation: settings.showTranslation,
                    showPlan: settings.showPlan,
                    showDay: settings.showDay,
                    showStreak: settings.showStreak,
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
                          transparent: transparent,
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

/// Latar transparan: permukaan kartu tidak digambar, tetapi aksen dekoratif
/// (panel gelap, lajur, bingkai) tetap tampil.
QurafyColors _noBackgroundColors(QurafyColors base) =>
    base.copyWith(paper: Colors.transparent, surface: Colors.transparent);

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
