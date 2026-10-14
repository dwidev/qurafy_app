import '../../domain/entities/khatam_group_analytics.dart';
import 'group_member_model.dart';
import 'member_reading_model.dart';

/// DTO `MemberDetail` (`docs/api-contract.md` §3.20.0, §3.20.14).
class MemberDetailModel extends KhatamMemberDetail {
  const MemberDetailModel({
    required super.member,
    required super.readings,
    required super.portionsDone,
    required super.portionsTaken,
    required super.versesRead,
  });

  factory MemberDetailModel.fromJson(Map<String, dynamic> json) {
    final member = GroupMemberModel.fromJson(
      json['member'] as Map<String, dynamic>,
    );
    final rawReadings = json['readings'] as List<dynamic>? ?? const [];
    final readings = rawReadings
        .whereType<Map<String, dynamic>>()
        .map(MemberReadingModel.fromJson)
        .toList();

    // Percayakan isi apa adanya pada server: dialah yang berwenang menyaring
    // bacaan/angka anggota tersembunyi (`docs/features/khatam-group.md` §4 —
    // "backend menyaring"). Klien **tidak** memaksa-nol di sini, karena host
    // boleh melihat seluruh progres anggota — memaksa-nol akan ikut menutupi
    // data yang sengaja dikirim server untuk host.
    return MemberDetailModel(
      member: member,
      readings: readings,
      portionsDone: json['portionsDone'] as int? ?? 0,
      portionsTaken: json['portionsTaken'] as int? ?? 0,
      versesRead: json['versesRead'] as int? ?? 0,
    );
  }
}
