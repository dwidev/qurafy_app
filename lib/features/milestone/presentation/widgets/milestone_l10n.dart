import 'package:flutter/widgets.dart';

import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/l10n/generated/app_localizations.dart';

import '../../domain/entities/milestone_trophy.dart';

/// Judul trofi dalam bahasa aktif.
String localizedMilestoneTitle(BuildContext context, MilestoneTrophy trophy) {
  final l10n = context.l10n;
  final code = trophy.code ?? '';
  return switch (code) {
    'juz_30' => l10n.milestoneTitleJuzKhatam,
    'pioneer_qurafy' => l10n.milestoneTitlePioneer,
    'ramadan_khatam_2027' => l10n.milestoneTitleRamadanKhatam,
    'dawn_guard' => l10n.milestoneTitleDawnGuardian,
    'night_guard' => l10n.milestoneTitleNightGuardian,
    'supporter_qurafy' => l10n.milestoneTitleSupporter,
    'first_pro_member' => l10n.milestoneTitleProMember,
    _ => _ladderTitle(l10n, trophy, code),
  };
}

String _ladderTitle(
  AppLocalizations l10n,
  MilestoneTrophy trophy,
  String code,
) {
  if (code.startsWith('juz_')) return l10n.milestoneTitleJuz(trophy.target);
  if (code.startsWith('activity_')) {
    return l10n.milestoneTitleSchedule(trophy.target);
  }
  if (code.startsWith('khatam_')) {
    return l10n.milestoneTitleKhatamOrdinal(trophy.target);
  }
  if (code.startsWith('streak_')) {
    return l10n.milestoneTitleStreak(trophy.target);
  }
  return trophy.title;
}

/// Deskripsi trofi dalam bahasa aktif.
String localizedMilestoneDescription(
  BuildContext context,
  MilestoneTrophy trophy, {
  String? overrideDescription,
}) {
  if (overrideDescription != null && overrideDescription.isNotEmpty) {
    return overrideDescription;
  }

  final l10n = context.l10n;
  final code = trophy.code ?? '';
  return switch (code) {
    'juz_30' => l10n.milestoneDescKhatam,
    'pioneer_qurafy' => l10n.milestoneDescPioneer,
    'ramadan_khatam_2027' => l10n.milestoneDescRamadanKhatam,
    'dawn_guard' => l10n.milestoneDescDawn,
    'night_guard' => l10n.milestoneDescNight,
    'ramadan_presence_2027' => l10n.milestoneDescRamadanPresence,
    'supporter_qurafy' => l10n.milestoneDescSupporter,
    'first_pro_member' => l10n.milestoneDescProMember,
    _ => _ladderDescription(l10n, trophy, code),
  };
}

String _ladderDescription(
  AppLocalizations l10n,
  MilestoneTrophy trophy,
  String code,
) {
  if (code.startsWith('juz_')) return l10n.milestoneDescJuz(trophy.target);
  if (code.startsWith('activity_')) {
    return l10n.milestoneDescSchedule(trophy.target);
  }
  if (code.startsWith('khatam_')) {
    return l10n.milestoneDescKhatamOrdinal(trophy.target);
  }
  if (code.startsWith('streak_')) {
    return l10n.milestoneDescStreak(trophy.target);
  }
  return trophy.description ?? l10n.milestoneDescDefault;
}
