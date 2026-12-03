import 'package:intl/intl.dart';
import 'package:qurafy_app/l10n/generated/app_localizations.dart';

import '../domain/constants/share_card_constants.dart';
import '../domain/entities/share_card_data.dart';
import '../domain/entities/share_card_stat.dart';
import '../domain/enums/share_card_backdrop.dart';
import '../domain/enums/share_card_corners.dart';
import '../domain/enums/share_card_gradient_option.dart';
import '../domain/enums/share_card_session_style.dart';

/// Label bahasa untuk latar foto kartu bagikan.
String shareCardBackdropLabel(
  ShareCardBackdrop backdrop,
  AppLocalizations l10n,
) => switch (backdrop) {
  ShareCardBackdrop.none => l10n.shareCardBackdropNone,
  ShareCardBackdrop.kaaba => l10n.shareCardBackdropKaaba,
  ShareCardBackdrop.haram => l10n.shareCardBackdropMakkah,
  ShareCardBackdrop.madinah => l10n.shareCardBackdropMadinah,
  ShareCardBackdrop.payung => l10n.shareCardBackdropUmbrella,
  ShareCardBackdrop.masjid => l10n.shareCardBackdropMosque,
  ShareCardBackdrop.desert => l10n.shareCardBackdropDesert,
  ShareCardBackdrop.gunung => l10n.shareCardBackdropMountain,
  ShareCardBackdrop.forest => l10n.shareCardBackdropForest,
  ShareCardBackdrop.sea => l10n.shareCardBackdropSea,
  ShareCardBackdrop.malam => l10n.shareCardBackdropNight,
};

/// Label bahasa untuk palet gradasi kartu bagikan.
String shareCardGradientLabel(
  ShareCardGradient gradient,
  AppLocalizations l10n,
) => switch (gradient) {
  ShareCardGradient.zamrud => l10n.shareCardGradientEmerald,
  ShareCardGradient.malam => l10n.shareCardGradientNight,
  ShareCardGradient.daun => l10n.shareCardGradientLeaf,
  ShareCardGradient.hijau => l10n.shareCardGradientGreen,
  ShareCardGradient.arang => l10n.shareCardGradientCharcoal,
  ShareCardGradient.mawar => l10n.shareCardGradientRose,
  ShareCardGradient.senja => l10n.shareCardGradientDusk,
  ShareCardGradient.lavender => l10n.shareCardGradientLavender,
  ShareCardGradient.krem => l10n.shareCardGradientCream,
  ShareCardGradient.samudra => l10n.shareCardGradientOcean,
  ShareCardGradient.toska => l10n.shareCardGradientTeal,
  ShareCardGradient.indigo => l10n.shareCardGradientIndigo,
  ShareCardGradient.anggur => l10n.shareCardGradientGrape,
  ShareCardGradient.zaitun => l10n.shareCardGradientOlive,
  ShareCardGradient.madu => l10n.shareCardGradientHoney,
  ShareCardGradient.kapas => l10n.shareCardGradientCotton,
};

/// Label bahasa untuk susunan kartu tilawah.
String shareCardSessionStyleLabel(
  ShareCardSessionStyle style,
  AppLocalizations l10n,
) => switch (style) {
  ShareCardSessionStyle.ringkas => l10n.shareCardSessionStyleCompact,
  ShareCardSessionStyle.sorot => l10n.shareCardSessionStyleSpotlight,
  ShareCardSessionStyle.lajur => l10n.shareCardSessionStyleColumn,
  ShareCardSessionStyle.pita => l10n.shareCardSessionStyleRibbon,
  ShareCardSessionStyle.lapis => l10n.shareCardSessionStyleLayer,
  ShareCardSessionStyle.tengah => l10n.shareCardSessionStyleCenter,
  ShareCardSessionStyle.malam => l10n.shareCardSessionStyleNight,
  ShareCardSessionStyle.ornamen => l10n.shareCardSessionStyleOrnament,
  ShareCardSessionStyle.meterai => l10n.shareCardSessionStyleSeal,
  ShareCardSessionStyle.hilal => l10n.shareCardSessionStyleCrescent,
  ShareCardSessionStyle.sinar => l10n.shareCardSessionStyleBeam,
  ShareCardSessionStyle.sahifah => l10n.shareCardSessionStyleFolio,
};

/// Label bahasa untuk bentuk sudut kartu bagikan.
String shareCardCornersLabel(ShareCardCorners corners, AppLocalizations l10n) =>
    switch (corners) {
      ShareCardCorners.rounded => l10n.shareCardCornersRounded,
      ShareCardCorners.flat => l10n.shareCardCornersFlat,
    };

/// Penutup teks bagikan dengan alamat web Qurafy.
String shareCardFooterText(AppLocalizations l10n) =>
    l10n.shareCardFooter(kShareCardDomainLabel);

/// Teks yang dikirim lewat aksi "Bagikan" untuk kartu apa pun.
String shareCardShareText(ShareCardData data, AppLocalizations l10n) {
  return switch (data) {
    ShareCardVerseData verse => [
      if (verse.arabicText.isNotEmpty) '﴿ ${verse.arabicText} ﴾',
      verse.sourceLabel,
      if (verse.translation.isNotEmpty) verse.translation,
      shareCardFooterText(l10n),
    ].join('\n\n'),
    ShareCardSessionData session => [
      session.sourceLabel,
      ?_sessionMeta(session, l10n),
      if (session.sessionRange.isNotEmpty) session.sessionRange,
      if (session.stats.isNotEmpty)
        session.stats.map((stat) => '${stat.value} ${stat.label}').join(' · '),
      shareCardFooterText(l10n),
    ].join('\n\n'),
  };
}

String? _sessionMeta(ShareCardSessionData session, AppLocalizations l10n) {
  final parts = <String>[
    ?((session.planName?.isNotEmpty ?? false) ? session.planName : null),
    if (session.dayNumber != null && session.totalDays != null)
      l10n.shareCardDayOfTotal(session.dayNumber!, session.totalDays!),
    if ((session.streakDays ?? 0) > 1)
      l10n.shareCardStreakDays(session.streakDays!),
  ];
  return parts.isEmpty ? null : parts.join(' · ');
}

/// Tanggal demo kartu, mengikuti bahasa aktif.
String shareCardDemoDate(AppLocalizations l10n) =>
    DateFormat('d MMMM yyyy').format(DateTime(2026, 11, 12));

/// Kartu ayat contoh untuk pratinjau tanpa data pembaca.
ShareCardVerseData shareCardDemoVerse(AppLocalizations l10n) {
  return ShareCardVerseData(
    surahName: 'Al-Insyirah',
    surahNameArabic: 'الشرح',
    surahNumber: '94',
    verseLabel: '5–6',
    arabicText: 'فَإِنَّ مَعَ ٱلْعُسْرِ يُسْرًا ۝ إِنَّ مَعَ ٱلْعُسْرِ يُسْرًا',
    translation: l10n.shareCardDemoTranslation,
    positionLabel: l10n.shareCardPositionLabel(596, 30),
    dateLabel: shareCardDemoDate(l10n),
  );
}

/// Kartu tilawah contoh untuk pratinjau tanpa data pembaca.
ShareCardSessionData shareCardDemoSession(AppLocalizations l10n) {
  return ShareCardSessionData(
    surahName: 'Al-Insyirah',
    surahNameArabic: 'الشرح',
    surahNumber: '94',
    verseLabel: '5–6',
    sessionRange: 'Al-Insyirah 5 → Al-Insyirah 6',
    stats: [
      ShareCardStat('25', l10n.shareCardStatMinutes),
      ShareCardStat('4', l10n.shareCardStatPages),
      ShareCardStat('12', l10n.shareCardStatStreak),
    ],
    positionLabel: l10n.shareCardPositionLabel(596, 30),
    sourceLabel: 'QS. Al-Insyirah · 94:5–6',
    dateLabel: shareCardDemoDate(l10n),
  );
}
