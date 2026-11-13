import 'package:flutter/widgets.dart';

/// Tinggi kanvas kartu aktif dan saklar elemen kartu.
///
/// [ShareCardFitText] butuh tinggi kanvas saat tinggi induknya tak terbatas;
/// template lain memakainya untuk tahu elemen mana yang disembunyikan.
class ShareCardCanvasScope extends InheritedWidget {
  final double height;
  final double fontScale;
  final Color? contentColor;
  final bool showWatermark;
  final bool showSurahName;
  final bool showArabic;
  final bool showTranslation;
  final bool showPlan;
  final bool showDay;
  final bool showStreak;

  const ShareCardCanvasScope({
    super.key,
    required this.height,
    required this.fontScale,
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

  static ShareCardCanvasScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ShareCardCanvasScope>();

  static double? heightOf(BuildContext context) => maybeOf(context)?.height;

  static double fontScaleOf(BuildContext context) =>
      maybeOf(context)?.fontScale ?? 1.0;

  static bool showsWatermark(BuildContext context) =>
      maybeOf(context)?.showWatermark ?? true;

  static bool showsSurahName(BuildContext context) =>
      maybeOf(context)?.showSurahName ?? true;

  static bool showsArabic(BuildContext context) =>
      maybeOf(context)?.showArabic ?? true;

  static bool showsTranslation(BuildContext context) =>
      maybeOf(context)?.showTranslation ?? true;

  static bool showsPlan(BuildContext context) =>
      maybeOf(context)?.showPlan ?? true;

  static bool showsDay(BuildContext context) =>
      maybeOf(context)?.showDay ?? true;

  static bool showsStreak(BuildContext context) =>
      maybeOf(context)?.showStreak ?? true;

  @override
  bool updateShouldNotify(ShareCardCanvasScope oldWidget) =>
      oldWidget.height != height ||
      oldWidget.fontScale != fontScale ||
      oldWidget.contentColor != contentColor ||
      oldWidget.showWatermark != showWatermark ||
      oldWidget.showSurahName != showSurahName ||
      oldWidget.showArabic != showArabic ||
      oldWidget.showTranslation != showTranslation ||
      oldWidget.showPlan != showPlan ||
      oldWidget.showDay != showDay ||
      oldWidget.showStreak != showStreak;
}
