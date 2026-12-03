import 'package:flutter/material.dart';

import '../../../../../../core/extensions/context_extension.dart';
import '../../../share_card_data.dart';
import '../../share_card_scope.dart';

/// Token & data turunan yang dipakai bersama semua susunan kartu tilawah.
///
/// Dihitung sekali per kartu supaya tiap widget susunan tinggal merangkai
/// layout tanpa mengulang aturan warna gelap/terang dan flag elemen.
class ShareCardSessionView {
  final QurafyColors colors;
  final QurafyTypography typography;
  final Color ink;
  final Color muted;
  final Color lineColor;
  final Color brandColor;
  final bool showsSource;
  final bool compact;

  final List<ShareCardStat> stats;
  final ShareCardStat primary;
  final List<ShareCardStat> rest;
  final String? planText;
  final String? dayText;
  final String? streakText;

  const ShareCardSessionView({
    required this.colors,
    required this.typography,
    required this.ink,
    required this.muted,
    required this.lineColor,
    required this.brandColor,
    required this.showsSource,
    required this.compact,
    required this.stats,
    required this.primary,
    required this.rest,
    required this.planText,
    required this.dayText,
    required this.streakText,
  });

  factory ShareCardSessionView.of(
    BuildContext context, {
    required ShareCardSessionData data,
    required ShareCardSessionStyle style,
    required bool darkBackdrop,
    required bool hasGradient,
  }) {
    final l10n = context.l10n;
    final colors = context.colors;
    final typography = context.typography;
    final override = ShareCardCanvasScope.maybeOf(context)?.contentColor;
    final isDark =
        darkBackdrop ||
        (!hasGradient &&
            (style == ShareCardSessionStyle.malam ||
                style == ShareCardSessionStyle.pita ||
                style == ShareCardSessionStyle.hilal ||
                style == ShareCardSessionStyle.sinar));
    final ink = isDark ? (override ?? Colors.white) : (override ?? colors.ink);
    final muted = isDark
        ? Colors.white.withValues(alpha: 0.62)
        : (override ?? colors.muted);
    final lineColor = isDark
        ? Colors.white.withValues(alpha: 0.18)
        : colors.edgeSoft;
    final brandColor = isDark ? Colors.white : colors.ink;
    final showsSource = ShareCardCanvasScope.showsSurahName(context);
    // Kanvas 16:9 lebih pendek — jarak & ukuran judul dirapatkan agar tidak
    // meluber, tanpa mengubah susunan.
    final compact = (ShareCardCanvasScope.heightOf(context) ?? 425.0) < 420.0;

    final stats = data.stats;
    final primary = stats.isNotEmpty
        ? stats.first
        : const ShareCardStat('-', '');
    final rest = stats.length > 1 ? stats.sublist(1) : const <ShareCardStat>[];

    // Meta rencana tampil sebagai data utama, bukan baris kaki kartu.
    final planText =
        ShareCardCanvasScope.showsPlan(context) &&
            (data.planName?.isNotEmpty ?? false)
        ? data.planName
        : null;
    final dayText =
        ShareCardCanvasScope.showsDay(context) &&
            data.dayNumber != null &&
            data.totalDays != null
        ? l10n.shareCardDayOfTotal(data.dayNumber!, data.totalDays!)
        : null;
    final streakText =
        ShareCardCanvasScope.showsStreak(context) && (data.streakDays ?? 0) > 1
        ? l10n.shareCardStreakDays(data.streakDays!)
        : null;

    return ShareCardSessionView(
      colors: colors,
      typography: typography,
      ink: ink,
      muted: muted,
      lineColor: lineColor,
      brandColor: brandColor,
      showsSource: showsSource,
      compact: compact,
      stats: stats,
      primary: primary,
      rest: rest,
      planText: planText,
      dayText: dayText,
      streakText: streakText,
    );
  }

  /// Padding dalam kartu, sama untuk semua susunan.
  static const EdgeInsets padding = EdgeInsets.fromLTRB(26.0, 24.0, 26.0, 22.0);
}
