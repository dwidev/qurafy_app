import '../../domain/entities/khatam_group_analytics.dart';
import 'dummy_weekly_activity_seed.dart';
import 'group_calendar_model.dart';
import 'group_member_contribution_model.dart';
import 'khatam_prayer_distribution_model.dart';
import 'member_detail_model.dart';
import 'progress_point_model.dart';
import 'slot_breakdown_model.dart';
import 'weekly_activity_group_model.dart';

/// DTO `GroupAnalytics` (`docs/api-contract.md` §3.20.0, §3.20.14).
class GroupAnalyticsModel extends KhatamGroupAnalytics {
  const GroupAnalyticsModel({
    required super.progress,
    required super.slots,
    required super.contributions,
    required super.memberDetails,
    required super.currentStreak,
    required super.longestStreak,
    required super.averagePortionsPerDay,
    required super.rangeStart,
    required super.rangeEnd,
    required super.weeklyActivity,
    required super.prayerDistribution,
    super.calendar,
  });

  factory GroupAnalyticsModel.fromJson(Map<String, dynamic> json) {
    final rawProgress = json['progress'] as List<dynamic>? ?? const [];
    final rawContributions =
        json['contributions'] as List<dynamic>? ?? const [];
    final rawMemberDetails =
        json['memberDetails'] as List<dynamic>? ?? const [];
    final rawWeeklyActivity = json['weeklyActivity'] as Map<String, dynamic>?;

    return GroupAnalyticsModel(
      progress: rawProgress
          .whereType<Map<String, dynamic>>()
          .map(ProgressPointModel.fromJson)
          .toList(),
      slots: SlotBreakdownModel.fromJson(
        json['slots'] as Map<String, dynamic>? ?? const {},
      ),
      contributions: rawContributions
          .whereType<Map<String, dynamic>>()
          .map(GroupMemberContributionModel.fromJson)
          .toList(),
      memberDetails: rawMemberDetails
          .whereType<Map<String, dynamic>>()
          .map(MemberDetailModel.fromJson)
          .toList(),
      currentStreak: json['currentStreak'] as int? ?? 0,
      longestStreak: json['longestStreak'] as int? ?? 0,
      averagePortionsPerDay:
          (json['averagePortionsPerDay'] as num?)?.toDouble() ?? 0,
      rangeStart:
          DateTime.tryParse(json['rangeStart'] as String? ?? '') ??
          DateTime.now(),
      rangeEnd:
          DateTime.tryParse(json['rangeEnd'] as String? ?? '') ??
          DateTime.now(),
      weeklyActivity: (() {
        // `weeklyActivity` boleh absen pada payload lama — klien menampilkan
        // pesan jujur, bukan data karangan.
        if (rawWeeklyActivity == null || rawWeeklyActivity.isEmpty) return null;
        return KhatamWeeklyActivityGroupModel.fromJson(rawWeeklyActivity);
      })(),
      prayerDistribution: (() {
        final raw = json['prayerDistribution'] as Map<String, dynamic>?;
        // SEED SEMENTARA: API belum mengirim sebaran jam sesi; isi dummy
        // (hanya di debug) agar kartu "Waktu tilawah grup" terisi.
        // Hapus cabang ini — dan `dummyPrayerDistribution()` — begitu API
        // mengirim `prayerDistribution`.
        if ((raw == null || raw.isEmpty) && useDummyWeeklyActivity) {
          return KhatamPrayerDistributionModel.fromJson(
            dummyPrayerDistribution(),
          );
        }
        return KhatamPrayerDistributionModel.fromJson(raw ?? const {});
      })(),
      calendar: (() {
        final raw = json['calendar'] as Map<String, dynamic>?;
        // `calendar` boleh absen pada payload lama — klien jatuh ke kalender
        // turunan dari `progress` (lihat `_GroupConsistencySection`).
        if (raw == null || raw.isEmpty) return null;
        return GroupCalendarModel.fromJson(raw);
      })(),
    );
  }
}
