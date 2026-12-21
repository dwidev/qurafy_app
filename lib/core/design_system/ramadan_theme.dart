import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'colors.dart';
import 'ramadan_brand.dart';
import 'ramadan_ornaments.dart';
import 'typography.dart';

/// [PageTransitionsBuilder] yang membungkus setiap rute halaman buram dengan
/// [RamadanRouteSurface] sebelum mendelegasikan animasi ke [delegate] bawaan
/// platform, sehingga latar dasar, pola geometris, dan ornamen atas ikut
/// bertransisi mulus tanpa ghosting antarhalaman.
class RamadanRoutePageTransitionsBuilder extends PageTransitionsBuilder {
  final PageTransitionsBuilder delegate;

  const RamadanRoutePageTransitionsBuilder({required this.delegate});

  @override
  Duration get transitionDuration => delegate.transitionDuration;

  @override
  Duration get reverseTransitionDuration => delegate.reverseTransitionDuration;

  @override
  DelegatedTransitionBuilder? get delegatedTransition =>
      delegate.delegatedTransition;

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final shouldWrap =
        route.opaque &&
        route.settings.name != RamadanRouteSurface.shellHostRouteName;
    final wrappedChild = shouldWrap
        ? RamadanRouteSurface(routeName: route.settings.name, child: child)
        : child;
    return delegate.buildTransitions(
      route,
      context,
      animation,
      secondaryAnimation,
      wrappedChild,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other is RamadanRoutePageTransitionsBuilder &&
            other.delegate == delegate);
  }

  @override
  int get hashCode => delegate.hashCode;
}

/// Palet aksen halus Mode Ramadan (muted antique gold dan emerald) yang dipakai
/// khusus pada ornamen, lencana, dan elemen Ramadan — bukan untuk mewarnai
/// seluruh latar halaman.
class RamadanOrnamentPalette {
  final Color gold;
  final Color goldSoft;
  final Color goldBorder;
  final Color emerald;
  final Color emeraldSoft;
  final Color emeraldBorder;
  final Color ketupatLight;
  final Color ketupatDark;
  final Color crescent;
  final Color star;

  const RamadanOrnamentPalette({
    required this.gold,
    required this.goldSoft,
    required this.goldBorder,
    required this.emerald,
    required this.emeraldSoft,
    required this.emeraldBorder,
    required this.ketupatLight,
    required this.ketupatDark,
    required this.crescent,
    required this.star,
  });

  static final RamadanOrnamentPalette light = RamadanOrnamentPalette(
    gold: const Color(0xFFB08A45),
    goldSoft: const Color(0xFFFBF8F1),
    goldBorder: const Color(0xFFC6A15B).withValues(alpha: 0.38),
    emerald: const Color(0xFF145A43),
    emeraldSoft: const Color(0xFF145A43).withValues(alpha: 0.07),
    emeraldBorder: const Color(0xFF145A43).withValues(alpha: 0.28),
    ketupatLight: const Color(0xFF145A43),
    ketupatDark: const Color(0xFF0F3D2E),
    crescent: const Color(0xFFB08A45),
    star: const Color(0xFF145A43),
  );

  static final RamadanOrnamentPalette dark = RamadanOrnamentPalette(
    gold: const Color(0xFFC6A15B),
    goldSoft: const Color(0xFFC6A15B).withValues(alpha: 0.12),
    goldBorder: const Color(0xFFC6A15B).withValues(alpha: 0.30),
    emerald: const Color(0xFF34D399),
    emeraldSoft: const Color(0xFF34D399).withValues(alpha: 0.12),
    emeraldBorder: const Color(0xFF34D399).withValues(alpha: 0.28),
    ketupatLight: const Color(0xFFC6A15B),
    ketupatDark: const Color(0xFF145A43),
    crescent: const Color(0xFFC6A15B),
    star: const Color(0xFF34D399),
  );

  /// Mengembalikan palet aksen Ramadan sesuai brightness tema aktif.
  static RamadanOrnamentPalette of(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return isDark ? dark : light;
  }
}

/// Helper tema Mode Ramadan 1448 H yang mempertahankan palet warna permukaan
/// bawaan Qurafy sembari membuat latar [Scaffold] dan [AppBar] transparan agar
/// latar geometris Ramadan tampak di belakang konten, sementara kartu dan
/// permukaan buram tetap bersih dan area pojok kanan atas [AppBar] disisakan
/// bagi ornamen atas foreground.
class RamadanTheme {
  RamadanTheme._();

  static const double topOrnamentWidth = 60.0;
  static const double topOrnamentHeight = 46.0;
  static const double topOrnamentTopOffset = 4.0;
  static const double topOrnamentRightInset = 8.0;
  static const double topOrnamentActionsRightPadding = 68.0;

  /// Mengembalikan builder transisi bawaan untuk [platform] tanpa membungkus
  /// ganda apabila [existing] sudah berupa [RamadanRoutePageTransitionsBuilder].
  static PageTransitionsBuilder _resolveBaseTransitionsBuilder(
    PageTransitionsBuilder? existing,
    TargetPlatform platform,
  ) {
    if (existing is RamadanRoutePageTransitionsBuilder) {
      return existing.delegate;
    }
    if (existing != null) {
      return existing;
    }
    return const PageTransitionsTheme().builders[platform] ??
        const ZoomPageTransitionsBuilder();
  }

  /// Menghasilkan salinan [base] dengan palet permukaan bawaan Qurafy
  /// ([QurafyColors.ramadanLight] / [QurafyColors.ramadanDark]), penanda
  /// [RamadanThemeMarker.active], [ThemeData.scaffoldBackgroundColor] dan
  /// [AppBarTheme.backgroundColor] transparan, [AppBarTheme.actionsPadding]
  /// kanan agar ikon aksi bergeser menjauhi ornamen pojok kanan atas, serta
  /// [PageTransitionsTheme] yang membungkus setiap rute buram dengan
  /// [RamadanRouteSurface].
  static ThemeData themeFor(ThemeData base) {
    final isDark = base.brightness == Brightness.dark;
    final colors = isDark
        ? QurafyColors.ramadanDark
        : QurafyColors.ramadanLight;
    final typography =
        base.extension<QurafyTypography>() ?? QurafyTypography.standard;
    final hairlineColor = isDark ? colors.edge : colors.edgeSoft;

    final updatedExtensions = base.extensions.values
        .where((ext) => ext is! QurafyColors && ext is! RamadanThemeMarker)
        .followedBy([colors, RamadanThemeMarker.active]);

    final pageTransitionsBuilders = <TargetPlatform, PageTransitionsBuilder>{
      for (final platform in TargetPlatform.values)
        platform: RamadanRoutePageTransitionsBuilder(
          delegate: _resolveBaseTransitionsBuilder(
            base.pageTransitionsTheme.builders[platform],
            platform,
          ),
        ),
    };

    return base.copyWith(
      scaffoldBackgroundColor: Colors.transparent,
      pageTransitionsTheme: PageTransitionsTheme(
        builders: pageTransitionsBuilders,
      ),
      colorScheme: (isDark ? ColorScheme.dark : ColorScheme.light)(
        primary: colors.accent,
        onPrimary: colors.onAccent,
        surface: colors.surface,
        onSurface: colors.ink,
        outline: colors.edge,
      ),
      appBarTheme: base.appBarTheme.copyWith(
        backgroundColor: Colors.transparent,
        foregroundColor: colors.ink,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        actionsPadding: const EdgeInsets.only(
          right: topOrnamentActionsRightPadding,
        ),
        iconTheme: IconThemeData(color: colors.ink),
        actionsIconTheme: IconThemeData(color: colors.ink),
        titleTextStyle: typography.heading.copyWith(
          fontWeight: FontWeight.w500,
          color: colors.ink,
          fontSize: 18.0,
        ),
        shape: Border(bottom: BorderSide(color: hairlineColor, width: 0.8)),
        systemOverlayStyle: SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
          statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
        ),
      ),
      cardTheme: base.cardTheme.copyWith(
        color: colors.surface,
        elevation: 0,
        shadowColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          side: BorderSide(color: hairlineColor, width: 1.0),
          borderRadius: BorderRadius.circular(8.0),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: hairlineColor,
        thickness: 1.0,
        space: 1.0,
      ),
      popupMenuTheme: base.popupMenuTheme.copyWith(
        color: colors.surface,
        elevation: 0,
        shadowColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          side: BorderSide(color: hairlineColor, width: 1.0),
          borderRadius: BorderRadius.circular(14.0),
        ),
        textStyle: typography.body.copyWith(color: colors.ink),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: colors.accent,
          foregroundColor: colors.onAccent,
          elevation: 0,
          shadowColor: Colors.transparent,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12.0),
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: colors.accent,
          foregroundColor: colors.onAccent,
          elevation: 0,
          shadowColor: Colors.transparent,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12.0),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: colors.ink,
          side: BorderSide(color: colors.edge, width: 1.0),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12.0),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: colors.accent),
      ),
      extensions: updatedExtensions,
    );
  }
}
