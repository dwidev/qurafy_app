import 'package:intl/intl.dart';

import '../../../../l10n/generated/app_localizations.dart';

export '../../../../l10n/generated/app_localizations.dart';
import '../../domain/entities/khatam_bersama_today.dart';
import '../../domain/entities/khatam_group.dart';
import '../../domain/entities/khatam_group_analytics.dart';
import '../../domain/entities/khatam_group_archive_summary.dart';
import '../../domain/entities/khatam_group_member.dart';
import '../../domain/entities/khatam_relay_slot.dart';

/// Pesan aksi grup yang berasal dari BLoC, siap diterjemahkan di widget.
///
/// BLoC tak memegang `BuildContext`, jadi ia hanya mengirim kode stabil ini;
/// terjemahannya dilakukan lewat [localizedKhatamGroupMessage].
abstract final class KhatamGroupMessage {
  static const slotTaken = 'khatamGroup:slotTaken';
  static const boardRegenerated = 'khatamGroup:boardRegenerated';
  static const groupDeleted = 'khatamGroup:groupDeleted';
  static const invitationAccepted = 'khatamGroup:invitationAccepted';
  static const invitationRejected = 'khatamGroup:invitationRejected';
  static const portionsRecalculated = 'khatamGroup:portionsRecalculated';
  static const groupFull = 'khatamGroup:groupFull';
  static const alreadyInActiveGroup = 'khatamGroup:alreadyInActiveGroup';
  static const invitationNotFound = 'khatamGroup:invitationNotFound';
  static const networkError = 'khatamGroup:networkError';
  static const errorGeneric = 'khatamGroup:errorGeneric';
}

/// Menerjemahkan galat grup yang membawa kode stabil.
///
/// Galat dari API sudah tiba dengan [message] terlokalisasi, jadi pesan tak
/// kosong dipertahankan. Validasi klien hanya membawa [code] (pesan kosong) dan
/// jatuh ke [AppLocalizations.errorGeneric] bila kodenya tak dikenal.
String localizedKhatamGroupError(
  AppLocalizations l10n,
  String? code,
  String? message,
) {
  if (code == 'NETWORK_ERROR') return l10n.khatamGroupErrorNetwork;
  if (code == 'CACHE_ERROR' ||
      code == 'VALIDATION_ERROR' ||
      code == 'UNEXPECTED_ERROR') {
    return l10n.errorGeneric;
  }
  final text = message?.trim() ?? '';
  if (text.isNotEmpty) return text;
  return switch (code) {
    'GROUP_NAME_REQUIRED' => l10n.khatamGroupNameRequired,
    'GROUP_TARGET_DATE_INVALID' => l10n.khatamGroupErrorTargetDate,
    'GROUP_RANGE_INVALID' => l10n.khatamGroupErrorRangeInvalid,
    'INVITE_CODE_NOT_FOUND' => l10n.khatamGroupErrorCodeRequired,
    'GROUP_NOT_FOUND' => l10n.khatamGroupErrorGroupNotFound,
    'GROUP_SESSION_TOO_SHORT' => l10n.khatamSaveMinOneMinute,
    _ => l10n.errorGeneric,
  };
}

/// Terjemahan kode pesan BLoC; kode asing (mis. pesan galat server) diteruskan
/// apa adanya supaya tak ada informasi yang hilang.
String localizedKhatamGroupMessage(AppLocalizations l10n, String message) {
  switch (message) {
    case KhatamGroupMessage.slotTaken:
      return l10n.khatamGroupMessageSlotTaken;
    case KhatamGroupMessage.boardRegenerated:
      return l10n.khatamGroupMessageBoardRegenerated;
    case KhatamGroupMessage.groupDeleted:
      return l10n.khatamGroupMessageGroupDeleted;
    case KhatamGroupMessage.invitationAccepted:
      return l10n.khatamGroupMessageInvitationAccepted;
    case KhatamGroupMessage.invitationRejected:
      return l10n.khatamGroupMessageInvitationRejected;
    case KhatamGroupMessage.portionsRecalculated:
      return l10n.khatamGroupMessagePortionsRecalculated;
    case KhatamGroupMessage.groupFull:
      return l10n.khatamGroupMessageGroupFull;
    case KhatamGroupMessage.alreadyInActiveGroup:
      return l10n.khatamGroupMessageAlreadyInActiveGroup;
    case KhatamGroupMessage.invitationNotFound:
      return l10n.khatamGroupMessageInvitationNotFound;
    case KhatamGroupMessage.networkError:
      return l10n.khatamGroupErrorNetwork;
    case KhatamGroupMessage.errorGeneric:
      return l10n.errorGeneric;
    default:
      return message;
  }
}

/// Tanggal panjang sesuai bahasa aktif, mis. `6 Oct 2026` / `6 Okt 2026`.
String khatamGroupLongDate(AppLocalizations l10n, DateTime date) =>
    DateFormat.yMMMMd(l10n.localeName).format(date);

/// Tanggal pendek sesuai bahasa aktif, mis. `6 Oct` / `6 Okt`.
String khatamGroupShortDate(AppLocalizations l10n, DateTime date) =>
    DateFormat('d MMM', l10n.localeName).format(date);

/// Nama bulan panjang sesuai bahasa aktif, mis. `October` / `Oktober`.
String khatamGroupMonthName(AppLocalizations l10n, DateTime date) =>
    DateFormat.MMMM(l10n.localeName).format(date);

/// Nama hari panjang sesuai bahasa aktif, mis. `Monday` / `Senin`.
String khatamGroupWeekdayName(AppLocalizations l10n, DateTime date) =>
    DateFormat.EEEE(l10n.localeName).format(date);

/// Inisial hari Senin–Minggu sesuai bahasa aktif untuk header kalender.
List<String> khatamGroupWeekdayInitials(AppLocalizations l10n) {
  final format = DateFormat.E(l10n.localeName);
  return [
    for (var day = 1; day <= 7; day++)
      format.format(DateTime(2024, 1, day)).substring(0, 1),
  ];
}

/// Selisih hari dari hari ini dalam bahasa aktif: `Hari ini`, `Kemarin`,
/// `Besok`, atau `N hari lalu`/`N hari lagi`.
String khatamGroupRelativeDay(AppLocalizations l10n, DateTime date) {
  final now = DateTime.now();
  final a = DateTime(date.year, date.month, date.day);
  final b = DateTime(now.year, now.month, now.day);
  final diff = a.difference(b).inDays;
  if (diff == 0) return l10n.coreTodayLabel;
  if (diff == -1) return l10n.khatamGroupYesterday;
  if (diff == 1) return l10n.khatamGroupTomorrow;
  if (diff < 0) return l10n.khatamGroupDaysAgo(-diff);
  return l10n.khatamGroupDaysLeft(diff);
}

extension KhatamGroupModeL10n on KhatamGroupMode {
  String localizedLabel(AppLocalizations l10n) => switch (this) {
    KhatamGroupMode.estafet => l10n.khatamGroupModeRelay,
    KhatamGroupMode.bersama => l10n.khatamGroupModeTogether,
  };

  String localizedDescription(AppLocalizations l10n) => switch (this) {
    KhatamGroupMode.estafet => l10n.khatamGroupModeRelayDesc,
    KhatamGroupMode.bersama => l10n.khatamGroupModeTogetherDesc,
  };
}

extension KhatamGroupArchiveStatusL10n on KhatamGroupArchiveStatus {
  String localizedLabel(AppLocalizations l10n) => switch (this) {
    KhatamGroupArchiveStatus.active => l10n.khatamGroupArchiveActive,
    KhatamGroupArchiveStatus.completed => l10n.khatamGroupArchiveCompleted,
    KhatamGroupArchiveStatus.left => l10n.khatamGroupArchiveLeft,
    KhatamGroupArchiveStatus.archived => l10n.khatamGroupArchiveArchived,
  };
}

extension KhatamGroupArchiveSummaryL10n on KhatamGroupArchiveSummary {
  String localizedStatusLabel(AppLocalizations l10n) =>
      status == KhatamGroupArchiveStatus.completed && !isComplete
      ? l10n.khatamGroupArchiveEnded
      : status.localizedLabel(l10n);
}

extension GroupMemberStatusL10n on GroupMemberStatus {
  String localizedLabel(AppLocalizations l10n) => switch (this) {
    GroupMemberStatus.active => l10n.khatamGroupMemberActive,
    GroupMemberStatus.pending => l10n.khatamGroupMemberPending,
  };
}

extension RelayStatusL10n on RelayStatus {
  String localizedLabel(AppLocalizations l10n) => switch (this) {
    RelayStatus.scheduled => l10n.khatamGroupRelayStatusScheduled,
    RelayStatus.taken => l10n.khatamGroupRelayStatusTaken,
    RelayStatus.done => l10n.khatamGroupRelayStatusDone,
    RelayStatus.missed => l10n.khatamGroupRelayStatusMissed,
  };
}

extension KhatamReadingStatusL10n on KhatamReadingStatus {
  String localizedLabel(AppLocalizations l10n) => switch (this) {
    KhatamReadingStatus.done => l10n.khatamGroupRelayStatusDone,
    KhatamReadingStatus.taken => l10n.khatamGroupRelayStatusTaken,
    KhatamReadingStatus.scheduled => l10n.khatamGroupRelayStatusScheduled,
    KhatamReadingStatus.missed => l10n.khatamGroupRelayStatusMissed,
  };
}

extension KhatamRelaySlotL10n on KhatamRelaySlot {
  String localizedHolderLabel(AppLocalizations l10n) {
    final name = member?.name;
    if (name == null || name.isEmpty) return l10n.khatamGroupSlotUnclaimed;
    return name;
  }

  String localizedReadActionLabel(AppLocalizations l10n) => switch (status) {
    RelayStatus.taken => l10n.khatamGroupReadContinue,
    RelayStatus.done => l10n.khatamGroupReadAgainToday,
    RelayStatus.missed => l10n.khatamGroupReadNow,
    RelayStatus.scheduled => l10n.khatamGroupReadStart,
  };
}

extension KhatamBersamaAggregateL10n on KhatamBersamaAggregate {
  String localizedLabel(AppLocalizations l10n) =>
      l10n.khatamGroupBersamaProgress(doneCount, totalCount);
}

extension KhatamGroupL10n on KhatamGroup {
  String localizedRemainingDaysLabel(AppLocalizations l10n) {
    if (daysRemaining > 0) return l10n.khatamGroupDaysLeft(daysRemaining);
    if (status == KhatamGroupStatus.completed) {
      return collectiveProgressPercent >= 100
          ? l10n.khatamGroupAlreadyComplete
          : l10n.khatamGroupAlreadyEnded;
    }
    return l10n.khatamGroupPastTarget;
  }
}

extension KhatamPrayerDistributionL10n on KhatamPrayerDistribution {
  String localizedPrimeTimeLabel(AppLocalizations l10n) {
    switch (primeTimeWindow) {
      case 'subuh':
        return l10n.khatamGroupPrayerSubuh;
      case 'dhuha':
        return l10n.khatamGroupPrayerDhuha;
      case 'dzuhur':
        return l10n.khatamGroupPrayerDzuhur;
      case 'ashar':
        return l10n.khatamGroupPrayerAshar;
      case 'maghrib':
        return l10n.khatamGroupPrayerMaghrib;
      case 'isya':
        return l10n.khatamGroupPrayerIsya;
      case 'night':
        return l10n.khatamGroupPrayerNight;
      case '':
        return '';
      default:
        return primeTimeWindow;
    }
  }
}
