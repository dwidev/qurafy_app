import '../../domain/entities/khatam_group_analytics.dart';
import 'dummy_weekly_activity_seed.dart';
import 'group_calendar_model.dart';
import 'group_member_contribution_model.dart';
import 'group_weekly_activity_bar_model.dart';
import 'khatam_prayer_distribution_model.dart';
import 'member_detail_model.dart';
import 'progress_point_model.dart';
import 'slot_breakdown_model.dart';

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
    final rawWeeklyActivity = json['weeklyActivity'] as List<dynamic>? ?? const [];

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
        final parsed = rawWeeklyActivity
            .whereType<Map<String, dynamic>>()
            .map(GroupWeeklyActivityBarModel.fromJson)
            .toList();
        // SEED SEMENTARA: bila API belum mengirim menit harian, isi data dummy
        // (hanya di debug) supaya seksi "Aktivitas mingguan" terisi.
        // Hapus cabang ini — dan `dummy_weekly_activity_seed.dart` — begitu API
        // menyediakan menit untuk rentang penuh.
        if (parsed.isEmpty && useDummyWeeklyActivity) {
          return dummyWeeklyActivity()
              .map(GroupWeeklyActivityBarModel.fromJson)
              .toList();
        }
        return parsed;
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
