import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/reader/mushaf/mushaf_ornaments.dart';
import 'share_card_data.dart';

/// Palet "mushaf" dari roadmap tema (`docs/design-system.md` §2.1) — dipakai
/// hanya untuk artwork kartu bagikan, bukan sebagai token UI baru.
const Color kMushafPaper = Color(0xFFFAF9F7);
const Color kMushafInk = Color(0xFF4A3F35);
const Color kMushafGold = Color(0xFFB08D57);

const Color _photoBlack = Color(0xFF0D0F10);
const Color _photoAccent = Color(0xFF4ADE80);
const Color _photoGlow = Color(0x8CFFFFFF);

const LinearGradient _photoScrim = LinearGradient(
  begin: Alignment.topCenter,
  end: Alignment.bottomCenter,
  colors: [Color(0x59000000), Color(0x1A000000), Color(0x8C000000)],
  stops: [0.0, 0.45, 1.0],
);

/// Gaya visual kartu bagikan. Semua gaya menerima isi yang sama; yang berbeda
/// hanya bahan, bingkai, dan susunannya.
enum ShareCardStyle {
  kertas,
  zamrud,
  mihrab,
  mushaf,
  malam,
  geometri,
  duaNada,
  sunyi,
  potret,
  kaca,
  lajur,
  bingkai,
}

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
                    child: _BackdropImage(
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
                  child: _CardCanvasScope(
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
                        final current = switch (data) {
                          final ShareCardVerseData verse =>
                            verse.withArabicText(verse.arabicTextFor(font)),
                          final ShareCardSessionData session => session,
                        };
                        return switch (current) {
                          ShareCardSessionData session => _sessionCard(
                            inner,
                            session,
                            sessionStyle,
                            darkBackdrop:
                                hasBackdrop || (hasGradient && gradientIsDark),
                            hasGradient: hasGradient,
                          ),
                          ShareCardVerseData verseData => switch (style) {
                            ShareCardStyle.kertas => _kertas(
                              inner,
                              verseData,
                              subject,
                            ),
                            ShareCardStyle.zamrud => _zamrud(
                              inner,
                              verseData,
                              subject,
                            ),
                            ShareCardStyle.mihrab => _mihrab(
                              inner,
                              verseData,
                              subject,
                              ratio,
                            ),
                            ShareCardStyle.mushaf => _mushaf(
                              inner,
                              verseData,
                              subject,
                              hasBackdrop,
                            ),
                            ShareCardStyle.malam => _malam(
                              inner,
                              verseData,
                              subject,
                            ),
                            ShareCardStyle.geometri => _geometri(
                              inner,
                              verseData,
                              subject,
                            ),
                            ShareCardStyle.duaNada => _duaNada(
                              inner,
                              verseData,
                              subject,
                            ),
                            ShareCardStyle.sunyi => _sunyi(
                              inner,
                              verseData,
                              subject,
                            ),
                            ShareCardStyle.potret => _potret(
                              inner,
                              verseData,
                              subject,
                              hasBackdrop,
                            ),
                            ShareCardStyle.kaca => _kaca(
                              inner,
                              verseData,
                              subject,
                              hasBackdrop,
                            ),
                            ShareCardStyle.lajur => _lajur(
                              inner,
                              verseData,
                              subject,
                              hasBackdrop,
                            ),
                            ShareCardStyle.bingkai => _bingkai(
                              inner,
                              verseData,
                              subject,
                              hasBackdrop,
                            ),
                          },
                        };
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

/// Foto latar dengan blur opsional. Saat blur aktif gambar diperbesar sedikit
/// supaya tepinya tidak ikut memudar dan menyisakan bingkai gelap.
class _BackdropImage extends StatelessWidget {
  final String asset;
  final double blur;

  const _BackdropImage({required this.asset, required this.blur});

  @override
  Widget build(BuildContext context) {
    final image = Image.asset(asset, fit: BoxFit.cover);
    if (blur < 0.05) return image;

    return ImageFiltered(
      imageFilter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
      child: Transform.scale(scale: 1.15, child: image),
    );
  }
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

String _subjectLabel(ShareCardSubject subject, ShareCardVerseData data) =>
    subject == ShareCardSubject.verse ? data.sourceLabel : 'Sesi tilawah';

Widget _arabic(
  QurafyTypography typography,
  String text,
  Color color,
  double size,
) {
  return Flexible(
    child: _FitText(
      text: text,
      kind: _CardTextKind.arabic,
      textDirection: TextDirection.rtl,
      heightFraction: 0.32,
      style: typography.arabic.copyWith(
        fontSize: size,
        height: 1.9,
        color: color,
      ),
    ),
  );
}

Widget _translation(
  QurafyTypography typography,
  String text,
  Color color, {
  double size = 11.5,
  bool flexible = true,
}) {
  final textWidget = _FitText(
    text: text,
    kind: _CardTextKind.translation,
    heightFraction: 0.22,
    style: typography.body.copyWith(fontSize: size, height: 1.55, color: color),
  );
  return flexible ? Flexible(child: textWidget) : textWidget;
}

/// Tinggi kanvas kartu aktif, dipakai [_FitText] saat tinggi induk tak terbatas.
class _CardCanvasScope extends InheritedWidget {
  final double height;
  final Color? contentColor;
  final bool showWatermark;
  final bool showSurahName;
  final bool showArabic;
  final bool showTranslation;
  final bool showPlan;
  final bool showDay;
  final bool showStreak;

  const _CardCanvasScope({
    required this.height,
    required this.contentColor,
    required this.showWatermark,
    required this.showSurahName,
    required this.showArabic,
    required this.showTranslation,
    required this.showPlan,
    required this.showDay,
    required this.showStreak,
    required super.child,
  });

  static _CardCanvasScope? _of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_CardCanvasScope>();

  static double? heightOf(BuildContext context) => _of(context)?.height;

  static bool showsWatermark(BuildContext context) =>
      _of(context)?.showWatermark ?? true;

  static bool showsSurahName(BuildContext context) =>
      _of(context)?.showSurahName ?? true;

  static bool showsArabic(BuildContext context) =>
      _of(context)?.showArabic ?? true;

  static bool showsTranslation(BuildContext context) =>
      _of(context)?.showTranslation ?? true;

  static bool showsPlan(BuildContext context) => _of(context)?.showPlan ?? true;

  static bool showsDay(BuildContext context) => _of(context)?.showDay ?? true;

  static bool showsStreak(BuildContext context) =>
      _of(context)?.showStreak ?? true;

  @override
  bool updateShouldNotify(_CardCanvasScope oldWidget) =>
      oldWidget.height != height ||
      oldWidget.contentColor != contentColor ||
      oldWidget.showWatermark != showWatermark ||
      oldWidget.showSurahName != showSurahName ||
      oldWidget.showArabic != showArabic ||
      oldWidget.showTranslation != showTranslation ||
      oldWidget.showPlan != showPlan ||
      oldWidget.showDay != showDay ||
      oldWidget.showStreak != showStreak;
}

/// Teks yang mengecil sampai seluruh isinya muat.
///
/// Ayat dan terjemahan panjang tidak dipotong elipsis: ukuran font diturunkan
/// lewat pencarian biner sampai paragraf muat di lebar dan tinggi yang
/// tersedia, jadi teks tetap mengalir selebar kartu (bukan menyusut jadi balok
/// kecil). Paragraf dirender lewat [RichText] dengan `style` yang sama persis
/// dengan yang diukur — [Text] mencampur `DefaultTextStyle` induk dan itu bisa
/// membuat tinggi asli sedikit berbeda dari hasil ukur.
/// Teks isi kartu — dipakai untuk menentukan flag tampil/sembunyi.
enum _CardTextKind { arabic, translation }

class _FitText extends StatelessWidget {
  final String text;
  final TextStyle style;
  final _CardTextKind kind;

  /// Porsi tinggi kanvas yang dipakai bila tinggi induk tak terbatas (mis. teks
  /// langsung di dalam `Column` tanpa `Flexible`).
  final double heightFraction;
  final TextDirection? textDirection;

  const _FitText({
    required this.text,
    required this.style,
    required this.kind,
    required this.heightFraction,
    this.textDirection,
  });

  @override
  Widget build(BuildContext context) {
    final visible = switch (kind) {
      _CardTextKind.arabic => _CardCanvasScope.showsArabic(context),
      _CardTextKind.translation => _CardCanvasScope.showsTranslation(context),
    };
    if (!visible) return const SizedBox.shrink();

    final canvasHeight = _CardCanvasScope.heightOf(context) ?? 425.0;
    final scaler = MediaQuery.textScalerOf(context);
    final direction = textDirection ?? TextDirection.ltr;

    return LayoutBuilder(
      builder: (context, constraints) {
        final maxWidth =
            constraints.maxWidth.isFinite && constraints.maxWidth > 0
            ? constraints.maxWidth
            : 300.0;
        final available = constraints.maxHeight.isFinite
            ? constraints.maxHeight
            : canvasHeight * heightFraction;
        // Dua piksel cadangan: baris terakhir tidak boleh menempel di tepi klip.
        final budget = math.max(available - 2.0, 1.0);
        final overrideColor = _CardCanvasScope._of(context)?.contentColor;
        final resolvedStyle = overrideColor == null
            ? style
            : style.copyWith(color: overrideColor);
        final baseSize = resolvedStyle.fontSize ?? 14.0;

        double heightAt(double size) {
          final painter = TextPainter(
            text: TextSpan(
              text: text,
              style: style.copyWith(fontSize: size),
            ),
            textDirection: direction,
            textAlign: TextAlign.center,
            textScaler: scaler,
          )..layout(maxWidth: maxWidth);
          final height = painter.height;
          painter.dispose();
          return height;
        }

        var fitted = baseSize;
        if (heightAt(baseSize) > budget) {
          var low = 3.0;
          var high = baseSize;
          for (var i = 0; i < 18; i++) {
            final mid = (low + high) / 2;
            if (heightAt(mid) <= budget) {
              low = mid;
            } else {
              high = mid;
            }
          }
          fitted = low;
        }

        return FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.center,
          child: SizedBox(
            width: maxWidth,
            child: RichText(
              textScaler: scaler,
              textAlign: TextAlign.center,
              textDirection: direction,
              text: TextSpan(
                text: text,
                style: resolvedStyle.copyWith(fontSize: fitted),
              ),
            ),
          ),
        );
      },
    );
  }
}

Widget _body(
  BuildContext context,
  ShareCardVerseData data,
  ShareCardSubject subject, {
  required Color textColor,
  required Color mutedColor,
  bool flexible = true,
}) {
  final typography = context.typography;
  return _translation(
    typography,
    data.translation,
    textColor,
    flexible: flexible,
  );
}

/// Label nama surah di kepala kartu; bisa disembunyikan lewat alat Elemen.
Widget _surahLabel(
  BuildContext context,
  ShareCardSubject subject,
  ShareCardVerseData data, {
  required TextStyle style,
}) {
  if (!_CardCanvasScope.showsSurahName(context)) {
    return const SizedBox.shrink();
  }
  return Text(_subjectLabel(subject, data), style: style);
}

Widget _brand(BuildContext context, Color color) {
  if (!_CardCanvasScope.showsWatermark(context)) {
    return const SizedBox.shrink();
  }

  final typography = context.typography;
  return Row(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Image.asset(
        'assets/logo.png',
        width: 20.0,
        height: 20.0,
        filterQuality: FilterQuality.medium,
        cacheWidth: 52,
      ),
      const SizedBox(width: 1.0),
      Text(
        'Qurafy',
        style: typography.fontVoice.copyWith(fontSize: 12.0, color: color),
      ),
    ],
  );
}

/// Label domain kartu, ditempatkan terpisah dari watermark brand.
Widget _domain(BuildContext context, Color color, {double? fontSize}) {
  return Text(
    kShareCardDomainLabel,
    maxLines: 1,
    overflow: TextOverflow.ellipsis,
    style: context.typography.caption.copyWith(
      fontSize: fontSize ?? 7.5,
      color: color.withValues(alpha: 0.65),
    ),
  );
}

Widget _footer(
  BuildContext context,
  ShareCardVerseData data, {
  required Color sourceColor,
  required Color brandColor,
  bool showDomain = true,
}) {
  return Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      if (showDomain) ...[
        Flexible(child: _domain(context, sourceColor)),
        const SizedBox(width: 10.0),
      ],
      Spacer(),
      _brand(context, brandColor),
    ],
  );
}

Widget _kertas(
  BuildContext context,
  ShareCardVerseData data,
  ShareCardSubject subject,
) {
  final colors = context.colors;
  final typography = context.typography;

  return Container(
    color: colors.surface,
    padding: const EdgeInsets.all(13.0),
    child: Container(
      padding: const EdgeInsets.fromLTRB(24.0, 22.0, 24.0, 20.0),
      decoration: BoxDecoration(
        border: Border.all(color: colors.edge, width: 1.0),
        borderRadius: BorderRadius.circular(12.0),
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Expanded(
                child: _surahLabel(
                  context,
                  subject,
                  data,
                  style: typography.caption.copyWith(
                    fontSize: 10.0,
                    color: colors.muted,
                  ),
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '${data.surahNumber}:${data.verseLabel}',
                    style: typography.caption.copyWith(
                      fontSize: 9.5,
                      color: colors.faint,
                    ),
                  ),
                  _domain(context, colors.faint),
                ],
              ),
            ],
          ),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const SizedBox(height: 18.0),
                _arabic(typography, data.arabicText, colors.ink, 20.0),
                const SizedBox(height: 14.0),
                Container(width: 26.0, height: 1.0, color: colors.accent),
                const SizedBox(height: 14.0),
                _body(
                  context,
                  data,
                  subject,
                  textColor: colors.body,
                  mutedColor: colors.muted,
                ),
              ],
            ),
          ),
          _footer(
            context,
            data,
            sourceColor: colors.faint,
            brandColor: colors.ink,
            showDomain: false,
          ),
        ],
      ),
    ),
  );
}

Widget _zamrud(
  BuildContext context,
  ShareCardVerseData data,
  ShareCardSubject subject,
) {
  final colors = context.colors;
  final typography = context.typography;

  return Container(
    decoration: BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [colors.accentDeep, colors.planSurfaceEnd],
      ),
    ),
    child: Stack(
      children: [
        Positioned.fill(
          child: CustomPaint(
            painter: _ArchStrokePainter(
              color: Colors.white.withValues(alpha: 0.10),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(26.0, 24.0, 26.0, 22.0),
          child: Column(
            children: [
              _brand(context, Colors.white70),
              _domain(context, Colors.white.withValues(alpha: 0.45)),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      '۞',
                      style: TextStyle(
                        fontSize: 28.0,
                        color: Colors.white.withValues(alpha: 0.45),
                      ),
                    ),
                    const SizedBox(height: 10.0),
                    _arabic(typography, data.arabicText, Colors.white, 20.0),
                    const SizedBox(height: 16.0),
                    _body(
                      context,
                      data,
                      subject,
                      textColor: Colors.white.withValues(alpha: 0.78),
                      mutedColor: Colors.white.withValues(alpha: 0.48),
                    ),
                  ],
                ),
              ),
              Text(
                data.sourceLabel,
                textAlign: TextAlign.center,
                style: typography.caption.copyWith(
                  fontSize: 9.5,
                  color: Colors.white.withValues(alpha: 0.45),
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

Widget _mihrab(
  BuildContext context,
  ShareCardVerseData data,
  ShareCardSubject subject,
  ShareCardRatio ratio,
) {
  final colors = context.colors;
  final typography = context.typography;
  final isFeed = ratio == ShareCardRatio.feed;

  return Container(
    color: colors.surface,
    padding: EdgeInsets.fromLTRB(
      22.0,
      isFeed ? 16.0 : 22.0,
      22.0,
      isFeed ? 12.0 : 18.0,
    ),
    child: Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _surahLabel(
                context,
                subject,
                data,
                style: typography.caption.copyWith(
                  fontSize: 10.0,
                  color: colors.muted,
                ),
              ),
            ),
            _domain(context, colors.faint),
          ],
        ),
        SizedBox(height: isFeed ? 8.0 : 14.0),
        Expanded(
          flex: isFeed ? 4 : 5,
          child: Stack(
            fit: StackFit.expand,
            children: [
              ClipPath(
                clipper: _ArchClipper(),
                child: ColoredBox(color: colors.accentFaint),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(
                  18.0,
                  isFeed ? 14.0 : 20.0,
                  18.0,
                  isFeed ? 10.0 : 12.0,
                ),
                child: Column(
                  children: [
                    if (!isFeed)
                      Text(
                        '۞',
                        style: TextStyle(fontSize: 26.0, color: colors.accent),
                      ),
                    if (!isFeed) const SizedBox(height: 6.0),
                    Expanded(
                      child: Center(
                        child: _FitText(
                          text: data.arabicText,
                          kind: _CardTextKind.arabic,
                          textDirection: TextDirection.rtl,
                          heightFraction: 0.32,
                          style: typography.arabic.copyWith(
                            fontSize: 18.0,
                            height: 1.9,
                            color: colors.ink,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: isFeed ? 10.0 : 16.0),
        Expanded(
          flex: isFeed ? 5 : 3,
          child: Center(
            child: _FitText(
              text: data.translation,
              kind: _CardTextKind.translation,
              heightFraction: 0.22,
              style: typography.body.copyWith(
                fontSize: 11.5,
                height: 1.55,
                color: colors.body,
              ),
            ),
          ),
        ),
        SizedBox(height: isFeed ? 8.0 : 12.0),
        _footer(
          context,
          data,
          sourceColor: colors.faint,
          brandColor: colors.ink,
          showDomain: false,
        ),
      ],
    ),
  );
}

Widget _mushaf(
  BuildContext context,
  ShareCardVerseData data,
  ShareCardSubject subject,
  bool onPhoto,
) {
  final typography = context.typography;
  final paper = onPhoto ? Colors.transparent : kMushafPaper;
  final ink = onPhoto ? Colors.white : kMushafInk;
  final gold = onPhoto ? Colors.white.withValues(alpha: 0.55) : kMushafGold;

  return Container(
    color: paper,
    padding: const EdgeInsets.all(15.0),
    child: Container(
      padding: const EdgeInsets.all(6.0),
      decoration: BoxDecoration(
        border: Border.all(color: gold.withValues(alpha: 0.45), width: 1.0),
      ),
      child: Container(
        padding: const EdgeInsets.fromLTRB(18.0, 18.0, 18.0, 16.0),
        decoration: BoxDecoration(
          border: Border.all(color: gold.withValues(alpha: 0.28), width: 0.8),
        ),
        child: Column(
          children: [
            Text('۞', style: TextStyle(fontSize: 26.0, color: gold)),
            const SizedBox(height: 10.0),
            _surahLabel(
              context,
              subject,
              data,
              style: typography.caption.copyWith(
                fontSize: 10.0,
                color: ink.withValues(alpha: 0.6),
              ),
            ),
            const SizedBox(height: 14.0),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _arabic(typography, data.arabicText, ink, 18.0),
                  const SizedBox(height: 14.0),
                  Row(
                    children: [
                      Expanded(child: Container(height: 0.8, color: gold)),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8.0),
                        child: Text(
                          '◆',
                          style: TextStyle(fontSize: 7.0, color: gold),
                        ),
                      ),
                      Expanded(child: Container(height: 0.8, color: gold)),
                    ],
                  ),
                  const SizedBox(height: 14.0),
                  _body(
                    context,
                    data,
                    subject,
                    textColor: ink.withValues(alpha: 0.85),
                    mutedColor: ink.withValues(alpha: 0.55),
                  ),
                ],
              ),
            ),
            _footer(
              context,
              data,
              sourceColor: ink.withValues(alpha: 0.55),
              brandColor: ink,
            ),
          ],
        ),
      ),
    ),
  );
}

Widget _malam(
  BuildContext context,
  ShareCardVerseData data,
  ShareCardSubject subject,
) {
  final colors = context.colors;
  final typography = context.typography;

  return Container(
    decoration: BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [colors.planSurfaceStart, colors.planSurfaceEnd],
      ),
    ),
    child: Stack(
      children: [
        Positioned.fill(
          child: CustomPaint(
            painter: _StarfieldPainter(
              color: Colors.white.withValues(alpha: 0.5),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(26.0, 24.0, 26.0, 22.0),
          child: Column(
            children: [
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _surahLabel(
                      context,
                      subject,
                      data,
                      style: typography.caption.copyWith(
                        fontSize: 10.0,
                        color: Colors.white.withValues(alpha: 0.4),
                      ),
                    ),
                    const SizedBox(height: 16.0),
                    _arabic(typography, data.arabicText, Colors.white, 21.0),
                    const SizedBox(height: 18.0),
                    _body(
                      context,
                      data,
                      subject,
                      textColor: Colors.white.withValues(alpha: 0.78),
                      mutedColor: Colors.white.withValues(alpha: 0.45),
                    ),
                  ],
                ),
              ),
              Container(
                height: 1.0,
                color: Colors.white.withValues(alpha: 0.10),
              ),
              const SizedBox(height: 14.0),
              _footer(
                context,
                data,
                sourceColor: Colors.white.withValues(alpha: 0.4),
                brandColor: Colors.white,
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

Widget _geometri(
  BuildContext context,
  ShareCardVerseData data,
  ShareCardSubject subject,
) {
  final colors = context.colors;
  final typography = context.typography;

  return Container(
    color: colors.surface,
    child: LayoutBuilder(
      builder: (context, constraints) => Column(
        children: [
          SizedBox(
            height: constraints.maxHeight * 0.245,
            child: Stack(
              children: [
                Positioned.fill(child: Container(color: colors.accentDeep)),
                Positioned.fill(
                  child: CustomPaint(
                    painter: _StarPatternPainter(
                      color: Colors.white.withValues(alpha: 0.16),
                    ),
                  ),
                ),
                Center(
                  child: Directionality(
                    textDirection: TextDirection.rtl,
                    child: Text(
                      data.surahNameArabic,
                      style: typography.arabic.copyWith(
                        fontSize: 26.0,
                        height: 1.6,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24.0, 22.0, 24.0, 20.0),
              child: Column(
                children: [
                  _surahLabel(
                    context,
                    subject,
                    data,
                    style: typography.caption.copyWith(
                      fontSize: 10.0,
                      color: colors.muted,
                    ),
                  ),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _arabic(typography, data.arabicText, colors.ink, 19.0),
                        const SizedBox(height: 14.0),
                        _body(
                          context,
                          data,
                          subject,
                          textColor: colors.body,
                          mutedColor: colors.muted,
                        ),
                      ],
                    ),
                  ),
                  _footer(
                    context,
                    data,
                    sourceColor: colors.faint,
                    brandColor: colors.ink,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

Widget _duaNada(
  BuildContext context,
  ShareCardVerseData data,
  ShareCardSubject subject,
) {
  final colors = context.colors;
  final typography = context.typography;

  return Container(
    color: colors.surface,
    child: Column(
      children: [
        Expanded(
          flex: 5,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(26.0, 24.0, 26.0, 22.0),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [colors.planSurfaceStart, colors.planSurfaceEnd],
              ),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    const Spacer(),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          data.dateLabel,
                          style: typography.caption.copyWith(
                            fontSize: 9.5,
                            color: Colors.white.withValues(alpha: 0.4),
                          ),
                        ),
                        _domain(context, Colors.white.withValues(alpha: 0.4)),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 6.0),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _arabic(typography, data.arabicText, Colors.white, 20.0),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        Expanded(
          flex: 5,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(26.0, 22.0, 26.0, 20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _surahLabel(
                  context,
                  subject,
                  data,
                  style: typography.caption.copyWith(
                    fontSize: 10.0,
                    color: colors.muted,
                  ),
                ),
                const SizedBox(height: 12.0),
                Expanded(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: _body(
                      context,
                      data,
                      subject,
                      textColor: colors.body,
                      mutedColor: colors.muted,
                      flexible: false,
                    ),
                  ),
                ),
                _footer(
                  context,
                  data,
                  sourceColor: colors.faint,
                  brandColor: colors.ink,
                  showDomain: false,
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}

Widget _sunyi(
  BuildContext context,
  ShareCardVerseData data,
  ShareCardSubject subject,
) {
  final colors = context.colors;
  final typography = context.typography;

  return Container(
    color: colors.paper,
    padding: const EdgeInsets.fromLTRB(30.0, 28.0, 30.0, 24.0),
    child: Column(
      children: [
        Row(
          children: [
            Container(width: 3.0, height: 24.0, color: colors.accent),
            const SizedBox(width: 10.0),
            Expanded(
              child: _surahLabel(
                context,
                subject,
                data,
                style: typography.label.copyWith(
                  fontSize: 11.0,
                  color: colors.muted,
                ),
              ),
            ),
          ],
        ),
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _arabic(typography, data.arabicText, colors.ink, 22.0),
              const SizedBox(height: 18.0),
              _body(
                context,
                data,
                subject,
                textColor: colors.body,
                mutedColor: colors.muted,
              ),
            ],
          ),
        ),
        Container(height: 1.0, color: colors.edgeSoft),
        const SizedBox(height: 12.0),
        _footer(
          context,
          data,
          sourceColor: colors.faint,
          brandColor: colors.ink,
        ),
      ],
    ),
  );
}

Widget _potret(
  BuildContext context,
  ShareCardVerseData data,
  ShareCardSubject subject,
  bool onPhoto,
) {
  final colors = context.colors;
  final typography = context.typography;

  return Container(
    color: onPhoto ? Colors.transparent : colors.paper,
    padding: const EdgeInsets.fromLTRB(28.0, 26.0, 28.0, 22.0),
    child: Stack(
      children: [
        Positioned.fill(
          child: IgnorePointer(
            child: Center(
              child: FractionallySizedBox(
                widthFactor: 0.82,
                child: AspectRatio(
                  aspectRatio: 1.0,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: onPhoto
                            ? Colors.white.withValues(alpha: 0.14)
                            : colors.edge,
                        width: 1.0,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Spacer(),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      data.dateLabel,
                      style: typography.caption.copyWith(
                        fontSize: 9.5,
                        color: colors.faint,
                      ),
                    ),
                    _domain(context, colors.faint),
                  ],
                ),
              ],
            ),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _arabic(typography, data.arabicText, colors.ink, 24.0),
                  const SizedBox(height: 18.0),
                  Container(width: 26.0, height: 1.0, color: colors.accent),
                  const SizedBox(height: 18.0),
                  _body(
                    context,
                    data,
                    subject,
                    textColor: colors.body,
                    mutedColor: colors.muted,
                  ),
                ],
              ),
            ),
            _footer(
              context,
              data,
              sourceColor: colors.faint,
              brandColor: colors.ink,
              showDomain: false,
            ),
          ],
        ),
      ],
    ),
  );
}

Widget _kaca(
  BuildContext context,
  ShareCardVerseData data,
  ShareCardSubject subject,
  bool onPhoto,
) {
  final colors = context.colors;
  final typography = context.typography;

  return Container(
    color: onPhoto ? Colors.transparent : colors.paper,
    padding: const EdgeInsets.all(22.0),
    child: Center(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20.0),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 18.0, sigmaY: 18.0),
          child: Container(
            padding: const EdgeInsets.fromLTRB(20.0, 22.0, 20.0, 18.0),
            decoration: BoxDecoration(
              color: onPhoto
                  ? Colors.black.withValues(alpha: 0.24)
                  : colors.surface,
              borderRadius: BorderRadius.circular(20.0),
              border: Border.all(
                color: onPhoto
                    ? Colors.white.withValues(alpha: 0.24)
                    : colors.edgeSoft,
                width: 1.0,
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _surahLabel(
                  context,
                  subject,
                  data,
                  style: typography.caption.copyWith(
                    fontSize: 10.0,
                    color: colors.muted,
                  ),
                ),
                const SizedBox(height: 14.0),
                _arabic(typography, data.arabicText, colors.ink, 18.0),
                const SizedBox(height: 14.0),
                Container(width: 26.0, height: 1.0, color: colors.accent),
                const SizedBox(height: 14.0),
                _body(
                  context,
                  data,
                  subject,
                  textColor: colors.body,
                  mutedColor: colors.muted,
                ),
                const SizedBox(height: 18.0),
                _footer(
                  context,
                  data,
                  sourceColor: colors.faint,
                  brandColor: colors.ink,
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

Widget _lajur(
  BuildContext context,
  ShareCardVerseData data,
  ShareCardSubject subject,
  bool onPhoto,
) {
  final colors = context.colors;
  final typography = context.typography;

  return Container(
    color: onPhoto ? Colors.transparent : colors.surface,
    child: Row(
      children: [
        Container(
          width: 58.0,
          color: onPhoto
              ? Colors.black.withValues(alpha: 0.28)
              : colors.accentDeep,
          padding: const EdgeInsets.symmetric(vertical: 20.0),
          child: Column(
            children: [
              Text(
                '۞',
                style: TextStyle(
                  fontSize: 24.0,
                  color: Colors.white.withValues(alpha: 0.8),
                ),
              ),
              const Spacer(),
              RotatedBox(
                quarterTurns: 3,
                child: _domain(
                  context,
                  Colors.white.withValues(alpha: 0.8),
                  fontSize: 8,
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20.0, 26.0, 22.0, 22.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _surahLabel(
                  context,
                  subject,
                  data,
                  style: typography.caption.copyWith(
                    fontSize: 10.0,
                    color: colors.muted,
                  ),
                ),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _arabic(typography, data.arabicText, colors.ink, 18.0),
                      const SizedBox(height: 14.0),
                      _body(
                        context,
                        data,
                        subject,
                        textColor: colors.body,
                        mutedColor: colors.muted,
                      ),
                    ],
                  ),
                ),
                _footer(
                  context,
                  data,
                  sourceColor: colors.faint,
                  brandColor: colors.ink,
                  showDomain: false,
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}

Widget _bingkai(
  BuildContext context,
  ShareCardVerseData data,
  ShareCardSubject subject,
  bool onPhoto,
) {
  final colors = context.colors;
  final typography = context.typography;

  return Container(
    color: onPhoto ? Colors.transparent : colors.paper,
    padding: const EdgeInsets.all(16.0),
    child: Container(
      decoration: BoxDecoration(
        color: onPhoto ? Colors.transparent : colors.surface,
        borderRadius: BorderRadius.circular(14.0),
        border: Border.all(
          color: onPhoto ? Colors.white.withValues(alpha: 0.40) : colors.edge,
          width: 1.0,
        ),
      ),
      padding: const EdgeInsets.fromLTRB(22.0, 28.0, 22.0, 20.0),
      child: Column(
        children: [
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _arabic(typography, data.arabicText, colors.ink, 19.0),
                const SizedBox(height: 18.0),
                Container(width: 26.0, height: 1.0, color: colors.accent),
                const SizedBox(height: 18.0),
                _body(
                  context,
                  data,
                  subject,
                  textColor: colors.body,
                  mutedColor: colors.muted,
                ),
              ],
            ),
          ),
          const SizedBox(height: 20.0),
          if (_CardCanvasScope.showsSurahName(context)) ...[
            Center(
              child: Text(
                '${_subjectLabel(subject, data)} · '
                '${data.surahNumber}:${data.verseLabel}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.end,
                style: typography.caption.copyWith(
                  fontSize: 9.5,
                  color: colors.faint,
                ),
              ),
            ),
          ],
          const SizedBox(height: 8.0),
          _footer(
            context,
            data,
            sourceColor: colors.faint,
            brandColor: colors.ink,
          ),
        ],
      ),
    ),
  );
}

Path _archPath(Size size) {
  final width = size.width;
  final springY = width * 0.62;
  return Path()
    ..moveTo(0, size.height)
    ..lineTo(0, springY)
    ..quadraticBezierTo(0, 0, width / 2, 0)
    ..quadraticBezierTo(width, 0, width, springY)
    ..lineTo(width, size.height)
    ..close();
}

class _ArchClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) => _archPath(size);

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

class _ArchStrokePainter extends CustomPainter {
  final Color color;

  const _ArchStrokePainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    final inset = size.width * 0.13;
    canvas.translate(inset, inset * 0.7);
    canvas.drawPath(
      _archPath(Size(size.width - inset * 2, size.height - inset)),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _ArchStrokePainter oldDelegate) =>
      oldDelegate.color != color;
}

class _StarPatternPainter extends CustomPainter {
  final Color color;

  const _StarPatternPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.9;

    const step = 30.0;
    const outer = 8.0;
    const inner = 3.4;

    for (var row = 0; row * step < size.height + step; row++) {
      for (var col = 0; col * step < size.width + step; col++) {
        final center = Offset(
          col * step + (row.isEven ? step / 2 : 0),
          row * step,
        );
        final path = Path();
        for (var i = 0; i < 16; i++) {
          final radius = i.isEven ? outer : inner;
          final angle = (math.pi / 8) * i - math.pi / 2;
          final point =
              center + Offset(math.cos(angle), math.sin(angle)) * radius;
          if (i == 0) {
            path.moveTo(point.dx, point.dy);
          } else {
            path.lineTo(point.dx, point.dy);
          }
        }
        path.close();
        canvas.drawPath(path, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _StarPatternPainter oldDelegate) =>
      oldDelegate.color != color;
}

/// Tabur bintang samar untuk gaya "malam" — posisi deterministik, bukan acak,
/// supaya kartu yang sama selalu tampil identik.
class _StarfieldPainter extends CustomPainter {
  final Color color;

  const _StarfieldPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint();
    for (var i = 0; i < 64; i++) {
      final dx = ((i * 73 + 17) % 100) / 100 * size.width;
      final dy = ((i * 41 + 7) % 100) / 100 * size.height;
      final alpha = 0.06 + ((i * 13) % 9) / 100;
      paint.color = color.withValues(alpha: alpha);
      canvas.drawCircle(Offset(dx, dy), i % 6 == 0 ? 1.2 : 0.7, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _StarfieldPainter oldDelegate) =>
      oldDelegate.color != color;
}

/// Pasangan warna gradasi untuk [ShareCardGradient], memakai token tema aktif.
List<Color> shareCardGradientColors(
  ShareCardGradient gradient,
  QurafyColors colors,
) => switch (gradient) {
  ShareCardGradient.zamrud => [colors.accentDeep, colors.planSurfaceEnd],
  ShareCardGradient.malam => [colors.planSurfaceStart, colors.planSurfaceEnd],
  ShareCardGradient.daun => [colors.accentDeep, colors.planSurfaceStart],
  ShareCardGradient.hijau => [colors.accent, colors.accentDeep],
  ShareCardGradient.arang => [colors.planSurfaceEnd, colors.planSurfaceStart],
  // Varian lembut: bukan palet UI, hanya gradasi artwork kartu bagikan.
  ShareCardGradient.mawar => const [Color(0xFFFBCFE8), Color(0xFFF472B6)],
  ShareCardGradient.senja => const [Color(0xFFFDE68A), Color(0xFFFB923C)],
  ShareCardGradient.lavender => const [Color(0xFFE9D5FF), Color(0xFFA78BFA)],
  ShareCardGradient.krem => const [Color(0xFFFEF3C7), Color(0xFFFCD34D)],
  ShareCardGradient.samudra => const [Color(0xFF38BDF8), Color(0xFF0C4A6E)],
  ShareCardGradient.toska => const [Color(0xFF5EEAD4), Color(0xFF0F766E)],
  ShareCardGradient.indigo => const [Color(0xFF818CF8), Color(0xFF312E81)],
  ShareCardGradient.anggur => const [Color(0xFFA78BFA), Color(0xFF4C1D95)],
  ShareCardGradient.zaitun => const [Color(0xFFB5C99A), Color(0xFF4D6B3C)],
  ShareCardGradient.madu => const [Color(0xFFFCD34D), Color(0xFFB45309)],
  ShareCardGradient.kapas => const [Color(0xFFF8FAFC), Color(0xFFCBD5E1)],
};

/// Gradasi gelap memakai teks putih; varian lembut memakai tinta gelap.
bool shareCardGradientUsesDarkInk(ShareCardGradient gradient) =>
    switch (gradient) {
      ShareCardGradient.mawar ||
      ShareCardGradient.senja ||
      ShareCardGradient.lavender ||
      ShareCardGradient.krem ||
      ShareCardGradient.kapas => false,
      _ => true,
    };

/// Kartu **hasil tilawah**: angka capaian jadi fokus, bukan teks ayat.
///
/// Lima susunan berbagi bahan yang sama dengan kartu ayat — latar foto, warna
/// huruf, dan rasio tetap dari alat di layar bagikan. Yang berbeda hanya
/// komposisi: nama surah Arab, rentang bacaan, dan capaian.
Widget _sessionCard(
  BuildContext context,
  ShareCardSessionData data,
  ShareCardSessionStyle style, {
  required bool darkBackdrop,
  required bool hasGradient,
}) {
  final colors = context.colors;
  final typography = context.typography;
  final override = _CardCanvasScope._of(context)?.contentColor;
  final isDark =
      darkBackdrop ||
      (!hasGradient &&
          (style == ShareCardSessionStyle.malam ||
              style == ShareCardSessionStyle.pita));
  final ink = isDark ? (override ?? Colors.white) : (override ?? colors.ink);
  final muted = isDark
      ? Colors.white.withValues(alpha: 0.62)
      : (override ?? colors.muted);
  final lineColor = isDark
      ? Colors.white.withValues(alpha: 0.18)
      : colors.edgeSoft;
  final brandColor = isDark ? Colors.white : colors.ink;
  final showsSource = _CardCanvasScope.showsSurahName(context);
  // Kanvas 16:9 lebih pendek — jarak & ukuran judul dirapatkan agar tidak
  // meluber, tanpa mengubah susunan.
  final compact = (_CardCanvasScope.heightOf(context) ?? 425.0) < 420.0;

  final stats = data.stats;
  final primary = stats.isNotEmpty ? stats.first : const ShareCardStat('-', '');
  final rest = stats.length > 1 ? stats.sublist(1) : const <ShareCardStat>[];

  // Meta rencana tampil sebagai data utama, bukan baris kaki kartu.
  final planText =
      _CardCanvasScope.showsPlan(context) &&
          (data.planName?.isNotEmpty ?? false)
      ? data.planName
      : null;
  final dayText =
      _CardCanvasScope.showsDay(context) &&
          data.dayNumber != null &&
          data.totalDays != null
      ? 'Hari ${data.dayNumber}/${data.totalDays}'
      : null;
  final streakText =
      _CardCanvasScope.showsStreak(context) && (data.streakDays ?? 0) > 1
      ? '${data.streakDays} hari beruntun'
      : null;

  Widget planLabel({TextAlign align = TextAlign.center}) => planText == null
      ? const SizedBox.shrink()
      : Text(
          planText,
          textAlign: align,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: typography.caption.copyWith(
            fontSize: 10.0,
            fontWeight: FontWeight.w500,
            color: muted,
          ),
        );

  Widget chip(String text, {bool streak = false}) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9.0, vertical: 3.0),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(100.0),
      border: Border.all(color: lineColor, width: 1.0),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (streak) ...[
          Icon(LucideIcons.flame, size: 10.0, color: colors.accent),
          const SizedBox(width: 4.0),
        ],
        Text(
          text,
          style: typography.caption.copyWith(fontSize: 9.5, color: muted),
        ),
      ],
    ),
  );

  Widget metaLine({TextAlign align = TextAlign.start}) {
    final parts = <String>[?dayText, ?streakText];
    if (parts.isEmpty) return const SizedBox.shrink();
    return Text(
      parts.join(' | '),
      textAlign: align,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: typography.caption.copyWith(
        fontSize: 10.0,
        height: 1.4,
        color: muted,
      ),
    );
  }

  Widget metaChips({bool center = true}) {
    if (dayText == null && streakText == null) return const SizedBox.shrink();
    return Wrap(
      alignment: center ? WrapAlignment.center : WrapAlignment.start,
      spacing: 6.0,
      runSpacing: 6.0,
      children: [
        if (dayText != null) chip(dayText),
        if (streakText != null) chip(streakText, streak: true),
      ],
    );
  }

  Widget surahTitle(double size, {TextAlign align = TextAlign.center}) => Text(
    data.surahNameArabic,
    textDirection: TextDirection.rtl,
    textAlign: align,
    maxLines: 1,
    overflow: TextOverflow.ellipsis,
    style: typography.arabic.copyWith(fontSize: size, height: 1.3, color: ink),
  );

  Widget range({TextAlign align = TextAlign.center}) => Text(
    data.sessionRange,
    textAlign: align,
    maxLines: 2,
    overflow: TextOverflow.ellipsis,
    style: typography.caption.copyWith(
      fontSize: 10.0,
      height: 1.45,
      color: muted,
    ),
  );

  Widget headline(double size) => Text(
    primary.value,
    style: typography.heading.copyWith(
      fontSize: size,
      fontWeight: FontWeight.w600,
      height: 1.0,
      color: ink,
    ),
  );

  Widget headlineUnit() => Padding(
    padding: const EdgeInsets.only(bottom: 7.0),
    child: Text(
      primary.label,
      style: typography.body.copyWith(fontSize: 12.0, color: muted),
    ),
  );

  Widget statColumn(ShareCardStat stat) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        stat.value,
        style: typography.heading.copyWith(
          fontSize: 18.0,
          fontWeight: FontWeight.w600,
          color: ink,
        ),
      ),
      const SizedBox(height: 2.0),
      Text(
        stat.label,
        style: typography.caption.copyWith(fontSize: 9.5, color: muted),
      ),
    ],
  );

  Widget sourceLine({TextAlign align = TextAlign.center}) => Text(
    data.sourceLabel,
    textAlign: align,
    maxLines: 1,
    overflow: TextOverflow.ellipsis,
    style: typography.caption.copyWith(fontSize: 9.5, color: muted),
  );

  /// Garis + roset 8 sudut — ornamen geometris Islam yang dipakai mushaf.
  Widget ornament() => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      Container(width: 28.0, height: 1.0, color: lineColor),
      const SizedBox(width: 8.0),
      SizedBox(
        width: 15.0,
        height: 15.0,
        child: CustomPaint(
          painter: AyahRosettePainter(
            fillColor: Colors.transparent,
            borderColor: colors.accent.withValues(alpha: 0.75),
            innerRingColor: colors.accent.withValues(alpha: 0.35),
            dotColor: colors.accentDeep,
          ),
        ),
      ),
      const SizedBox(width: 8.0),
      Container(width: 28.0, height: 1.0, color: lineColor),
    ],
  );

  Widget headerRow() => Row(
    children: [
      _brand(context, brandColor),
      const Spacer(),
      Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            data.dateLabel,
            style: typography.caption.copyWith(fontSize: 9.5, color: muted),
          ),
          _domain(context, muted),
        ],
      ),
    ],
  );

  final body = switch (style) {
    ShareCardSessionStyle.ringkas => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        headerRow(),
        const SizedBox(height: 12.0),
        planLabel(align: TextAlign.start),
        const SizedBox(height: 3.0),
        metaLine(),
        const Spacer(),
        if (data.surahNameArabic.isNotEmpty) surahTitle(26.0),
        if (data.sessionRange.isNotEmpty) ...[
          const SizedBox(height: 4.0),
          range(),
        ],
        const SizedBox(height: 16.0),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            headline(52.0),
            const SizedBox(width: 6.0),
            headlineUnit(),
          ],
        ),
        const SizedBox(height: 14.0),
        Container(height: 1.0, color: lineColor),
        const SizedBox(height: 12.0),
        if (rest.isNotEmpty)
          Row(
            children: [
              for (final stat in rest) Expanded(child: statColumn(stat)),
            ],
          ),
        const Spacer(),
        if (showsSource) sourceLine(),
      ],
    ),

    ShareCardSessionStyle.sorot => Column(
      children: [
        Row(children: [const Spacer(), _domain(context, muted)]),
        planLabel(),
        const SizedBox(height: 6.0),
        metaChips(),
        const Spacer(),
        if (data.surahNameArabic.isNotEmpty) surahTitle(30.0),
        if (data.sessionRange.isNotEmpty) ...[
          const SizedBox(height: 3.0),
          range(),
        ],
        const SizedBox(height: 18.0),
        headline(60.0),
        const SizedBox(height: 4.0),
        Text(
          primary.label,
          style: typography.body.copyWith(fontSize: 12.0, color: muted),
        ),
        const SizedBox(height: 16.0),
        Container(width: 28.0, height: 1.0, color: colors.accent),
        const SizedBox(height: 16.0),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 24.0,
          runSpacing: 4.0,
          children: [
            for (final stat in rest)
              Text(
                '${stat.value} ${stat.label}',
                style: typography.caption.copyWith(
                  fontSize: 10.5,
                  color: muted,
                ),
              ),
          ],
        ),
        const Spacer(),
        if (showsSource) ...[sourceLine(), const SizedBox(height: 8.0)],
        _brand(context, brandColor),
      ],
    ),

    ShareCardSessionStyle.lajur => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        headerRow(),
        const SizedBox(height: 8.0),
        planLabel(align: TextAlign.start),
        const SizedBox(height: 3.0),
        metaLine(),
        const Spacer(),
        if (data.surahNameArabic.isNotEmpty)
          surahTitle(24.0, align: TextAlign.start),
        if (data.sessionRange.isNotEmpty) ...[
          const SizedBox(height: 3.0),
          range(align: TextAlign.start),
        ],
        const SizedBox(height: 14.0),
        for (final stat in stats) ...[
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 3.0),
                  child: Text(
                    stat.label,
                    style: typography.body.copyWith(
                      fontSize: 11.0,
                      color: muted,
                    ),
                  ),
                ),
              ),
              Text(
                stat.value,
                style: typography.heading.copyWith(
                  fontSize: 28.0,
                  fontWeight: FontWeight.w600,
                  height: 1.0,
                  color: ink,
                ),
              ),
            ],
          ),
          const SizedBox(height: 7.0),
          Container(height: 1.0, color: lineColor),
          const SizedBox(height: 7.0),
        ],
        const Spacer(),
        Row(
          children: [
            const Spacer(),
            if (showsSource) Flexible(child: sourceLine(align: TextAlign.end)),
          ],
        ),
      ],
    ),

    ShareCardSessionStyle.pita => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        headerRow(),
        const SizedBox(height: 10.0),
        planLabel(),
        const SizedBox(height: 6.0),
        metaChips(),
        const Spacer(),
        if (data.surahNameArabic.isNotEmpty) surahTitle(26.0),
        if (data.sessionRange.isNotEmpty) ...[
          const SizedBox(height: 4.0),
          range(),
        ],
        const SizedBox(height: 16.0),
        ClipRRect(
          borderRadius: BorderRadius.circular(16.0),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 14.0, sigmaY: 14.0),
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 16.0,
                vertical: 14.0,
              ),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(16.0),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.24),
                  width: 1.0,
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  headline(44.0),
                  const SizedBox(width: 6.0),
                  headlineUnit(),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 16.0),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 24.0,
          runSpacing: 4.0,
          children: [
            for (final stat in rest)
              Text(
                '${stat.value} ${stat.label}',
                style: typography.caption.copyWith(
                  fontSize: 10.5,
                  color: muted,
                ),
              ),
          ],
        ),
        const Spacer(),
        if (showsSource) sourceLine(),
      ],
    ),

    ShareCardSessionStyle.lapis => Stack(
      fit: StackFit.expand,
      children: [
        if (data.surahNameArabic.isNotEmpty)
          Center(
            child: Opacity(
              opacity: 0.10,
              child: Text(
                data.surahNameArabic,
                textDirection: TextDirection.rtl,
                maxLines: 1,
                style: typography.arabic.copyWith(
                  fontSize: 120.0,
                  height: 1.0,
                  color: ink,
                ),
              ),
            ),
          ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            headerRow(),
            const SizedBox(height: 10.0),
            planLabel(align: TextAlign.start),
            const SizedBox(height: 3.0),
            metaLine(),
            const Spacer(),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                headline(56.0),
                const SizedBox(width: 6.0),
                headlineUnit(),
              ],
            ),
            if (data.sessionRange.isNotEmpty) ...[
              const SizedBox(height: 6.0),
              range(align: TextAlign.start),
            ],
            const SizedBox(height: 16.0),
            Container(width: 26.0, height: 1.0, color: colors.accent),
            const SizedBox(height: 14.0),
            if (rest.isNotEmpty)
              Row(
                children: [
                  for (final stat in rest) Expanded(child: statColumn(stat)),
                ],
              ),
            const Spacer(),
            if (showsSource) sourceLine(),
          ],
        ),
      ],
    ),

    ShareCardSessionStyle.tengah => Column(
      children: [
        Row(children: [const Spacer(), _domain(context, muted)]),
        const Spacer(),
        planLabel(),
        const SizedBox(height: 6.0),
        metaChips(),
        SizedBox(height: compact ? 10.0 : 16.0),
        if (data.surahNameArabic.isNotEmpty) surahTitle(30.0),
        if (data.sessionRange.isNotEmpty) ...[
          const SizedBox(height: 4.0),
          range(),
        ],
        SizedBox(height: compact ? 10.0 : 18.0),
        ornament(),
        const SizedBox(height: 18.0),
        headline(56.0),
        const SizedBox(height: 4.0),
        Text(
          primary.label,
          style: typography.body.copyWith(fontSize: 12.0, color: muted),
        ),
        const SizedBox(height: 16.0),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 24.0,
          runSpacing: 4.0,
          children: [
            for (final stat in rest)
              Text(
                '${stat.value} ${stat.label}',
                style: typography.caption.copyWith(
                  fontSize: 10.5,
                  color: muted,
                ),
              ),
          ],
        ),
        const Spacer(),
        _brand(context, brandColor),
      ],
    ),

    ShareCardSessionStyle.malam => Stack(
      fit: StackFit.expand,
      children: [
        CustomPaint(
          painter: _StarfieldPainter(
            color: Colors.white.withValues(alpha: 0.5),
          ),
        ),
        Column(
          children: [
            Row(children: [const Spacer(), _domain(context, muted)]),
            const Spacer(),
            planLabel(),
            const SizedBox(height: 6.0),
            metaChips(),
            SizedBox(height: compact ? 8.0 : 16.0),
            if (data.surahNameArabic.isNotEmpty) surahTitle(30.0),
            if (data.sessionRange.isNotEmpty) ...[
              const SizedBox(height: 4.0),
              range(),
            ],
            SizedBox(height: compact ? 10.0 : 18.0),
            ornament(),
            SizedBox(height: compact ? 10.0 : 18.0),
            headline(compact ? 46.0 : 56.0),
            const SizedBox(height: 4.0),
            Text(
              primary.label,
              style: typography.body.copyWith(fontSize: 12.0, color: muted),
            ),
            const SizedBox(height: 16.0),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 24.0,
              runSpacing: 4.0,
              children: [
                for (final stat in rest)
                  Text(
                    '${stat.value} ${stat.label}',
                    style: typography.caption.copyWith(
                      fontSize: 10.5,
                      color: muted,
                    ),
                  ),
              ],
            ),
            const Spacer(),
            _brand(context, brandColor),
          ],
        ),
      ],
    ),

    ShareCardSessionStyle.ornamen => LayoutBuilder(
      builder: (context, constraints) {
        const baseGap = 30.0;
        return Stack(
          fit: StackFit.expand,
          children: [
            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(
                  painter: _DomeBackdropPainter(
                    baseInset: baseGap,
                    fillTop: colors.accentSoft,
                    fillBottom: colors.accentFaint,
                    borderColor: colors.accent.withValues(alpha: 0.30),
                    innerLineColor: colors.accent.withValues(alpha: 0.16),
                  ),
                ),
              ),
            ),
            if (_CardCanvasScope.showsWatermark(context))
              Positioned(
                left: 0.0,
                right: 0.0,
                bottom: baseGap - 8.0,
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10.0),
                    color: colors.accentFaint,
                    child: _brand(context, brandColor),
                  ),
                ),
              ),
            Padding(
              padding: EdgeInsets.only(
                bottom: baseGap + (compact ? 6.0 : 18.0),
              ),
              child: Column(
                children: [
                  Row(children: [const Spacer(), _domain(context, muted)]),
                  const Spacer(),
                  planLabel(),
                  const SizedBox(height: 6.0),
                  metaChips(),
                  const SizedBox(height: 16.0),
                  if (data.surahNameArabic.isNotEmpty) surahTitle(30.0),
                  if (data.sessionRange.isNotEmpty) ...[
                    const SizedBox(height: 4.0),
                    range(),
                  ],
                  SizedBox(height: compact ? 8.0 : 16.0),
                  ornament(),
                  SizedBox(height: compact ? 8.0 : 16.0),
                  headline(compact ? 44.0 : 54.0),
                  const SizedBox(height: 4.0),
                  Text(
                    primary.label,
                    style: typography.body.copyWith(
                      fontSize: 12.0,
                      color: muted,
                    ),
                  ),
                  const SizedBox(height: 14.0),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 24.0,
                    runSpacing: 4.0,
                    children: [
                      for (final stat in rest)
                        Text(
                          '${stat.value} ${stat.label}',
                          style: typography.caption.copyWith(
                            fontSize: 10.5,
                            color: muted,
                          ),
                        ),
                    ],
                  ),
                  const Spacer(),
                ],
              ),
            ),
          ],
        );
      },
    ),
  };

  final background = switch (style) {
    ShareCardSessionStyle.malam => BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [colors.planSurfaceStart, colors.planSurfaceEnd],
      ),
    ),
    ShareCardSessionStyle.pita => BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [colors.planSurfaceStart, colors.planSurfaceEnd],
      ),
    ),
    _ => BoxDecoration(color: colors.paper),
  };

  return Container(
    decoration: background,
    padding: const EdgeInsets.fromLTRB(26.0, 24.0, 26.0, 22.0),
    child: body,
  );
}

/// Kubah berwarna (bentuk mihrab) untuk latar kartu "Ornamen".
///
/// Bentuknya meniru lengkung mihrab mushaf: kaki lurus, puncak melengkung.
/// Isi berupa gradasi sangat muda agar teks tetap terbaca, dengan garis tepi
/// dan satu garis dalam sebagai ornamen.
class _DomeBackdropPainter extends CustomPainter {
  /// Jarak dasar kubah dari tepi bawah kartu — tempat logo Qurafy menyatu.
  final double baseInset;
  final Color fillTop;
  final Color fillBottom;
  final Color borderColor;
  final Color innerLineColor;

  const _DomeBackdropPainter({
    required this.baseInset,
    required this.fillTop,
    required this.fillBottom,
    required this.borderColor,
    required this.innerLineColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final inset = size.width * 0.09;
    final width = size.width - inset * 2;
    final height = size.height - baseInset;

    final path = _archPath(Size(width, height));
    canvas.save();
    canvas.translate(inset, baseInset);

    final fill = Paint()
      ..style = PaintingStyle.fill
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [fillTop, fillBottom],
      ).createShader(Rect.fromLTWH(0, 0, width, height));
    canvas.drawPath(path, fill);

    final border = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..color = borderColor;
    canvas.drawPath(path, border);

    canvas.translate(8.0, 0.0);
    final innerPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8
      ..color = innerLineColor;
    canvas.drawPath(_archPath(Size(width - 16.0, height - 8.0)), innerPaint);

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _DomeBackdropPainter oldDelegate) =>
      oldDelegate.baseInset != baseInset ||
      oldDelegate.fillTop != fillTop ||
      oldDelegate.fillBottom != fillBottom ||
      oldDelegate.borderColor != borderColor ||
      oldDelegate.innerLineColor != innerLineColor;
}
