import '../../domain/entities/khatam_group_analytics.dart';
import 'group_member_model.dart';
import 'member_reading_model.dart';

/// DTO `MemberRelayAnalytics` (`docs/api-contract.md` §3.20.14).
class MemberRelayAnalyticsModel extends KhatamMemberRelayAnalytics {
  const MemberRelayAnalyticsModel({
    required super.member,
    required super.readings,
    required super.portionsDone,
    required super.portionsTaken,
    required super.versesRead,
  });

  factory MemberRelayAnalyticsModel.fromJson(Map<String, dynamic> json) {
    final rawReadings = json['readings'] as List<dynamic>? ?? const [];

    // Percayakan isi apa adanya pada server — dialah yang berwenang menyaring
    // bacaan/angka anggota tersembunyi (host & diri sendiri dikecualikan).
    // Klien tidak memaksa-nol di sini, sama seperti `MemberDetailModel`.
    return MemberRelayAnalyticsModel(
      member: GroupMemberModel.fromJson(
        json['member'] as Map<String, dynamic>,
      ),
      readings: rawReadings
          .whereType<Map<String, dynamic>>()
          .map(MemberReadingModel.fromJson)
          .toList(),
      portionsDone: json['portionsDone'] as int? ?? 0,
      portionsTaken: json['portionsTaken'] as int? ?? 0,
      versesRead: json['versesRead'] as int? ?? 0,
    );
  }
}
