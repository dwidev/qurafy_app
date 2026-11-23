import '../../../domain/repositories/khatam_group_repository.dart';

/// DTO request buat grup (`docs/api-contract.md` §3.20.2).
///
/// `mode` selalu `"estafet"` di v1 — mode `bersama` ditunda dan server menolak
/// nilai lain dengan `422 GROUP_MODE_UNSUPPORTED`.
class CreateGroupRequestModel {
  final String name;
  final String mode;
  final String targetDate;

  /// Nama **IANA** zona rumah pengguna (mis. `Asia/Jakarta`). Default
  /// `Asia/Jakarta` meniru default server bila kosong (§3.20.2).
  final String timezone;

  final List<String> inviteUserIds;

  /// Jadwal mulai (`YYYY-MM-DD`) atau `null` bila host memilih "hari ini".
  /// Kosong = grup bebas dimulai kapan saja; tanggal ke depan = grup terkunci
  /// sampai tanggal itu lalu mulai otomatis (§3.20.2).
  final String? startDate;

  /// `true` = yang diundang langsung jadi anggota aktif (tanpa ACC); `false`
  /// (bawaan) = masuk sebagai undangan pending (§3.20.2).
  final bool autoJoin;

  /// Titik mulai bacaan dari juz (1–29) atau surah (1–78, maks An-Naba).
  /// Maksimal salah satu terisi; keduanya kosong berarti khatam penuh.
  final int? startJuz;
  final int? startSurah;

  const CreateGroupRequestModel({
    required this.name,
    this.mode = 'estafet',
    required this.targetDate,
    this.timezone = 'Asia/Jakarta',
    this.inviteUserIds = const [],
    this.startDate,
    this.autoJoin = false,
    this.startJuz,
    this.startSurah,
  });

  factory CreateGroupRequestModel.fromDomain(CreateGroupParams params) {
    return CreateGroupRequestModel(
      name: params.name,
      mode: 'estafet',
      targetDate: params.targetDate,
      timezone: params.timezone,
      inviteUserIds: params.inviteUserIds,
      startDate: params.startDate,
      autoJoin: params.autoJoin,
      startJuz: params.startJuz,
      startSurah: params.startSurah,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'mode': mode,
      'targetDate': targetDate,
      'timezone': timezone,
      if (inviteUserIds.isNotEmpty) 'inviteUserIds': inviteUserIds,
      // `startDate` hanya dikirim bila ada — kosong berarti "hari ini"
      // (bawaan server), jadi tak perlu field-nya (§3.20.2).
      if (startDate != null) 'startDate': startDate,
      if (autoJoin) 'autoJoin': autoJoin,
      if (startJuz != null) 'startJuz': startJuz,
      if (startSurah != null) 'startSurah': startSurah,
    };
  }
}
