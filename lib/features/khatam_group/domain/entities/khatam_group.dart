import 'package:equatable/equatable.dart';

import 'khatam_group_member.dart';

/// Mode kelompok Khatam Bareng.
///
/// Mode terkunci setelah grup dibuat — tidak ada aksi ganti mode di UI
/// (`docs/khatam-group-ui.md` §2.4). v1 hanya mendukung [estafet]; mode
/// [bersama] ditunda (`docs/khatam-group-implementation-roadmap.md` §4).
enum KhatamGroupMode {
  estafet('Estafet', 'Bacaan dibagi rata, dibaca bergiliran.'),
  bersama('Khatam Bersama', 'Satu bagian yang sama, dibaca bersama.');

  const KhatamGroupMode(this.label, this.description);

  /// Label badge yang tampil di kartu & header.
  final String label;

  /// Deskripsi singkat di sheet buat grup.
  final String description;

  /// Nilai `mode` wire (§3.20.0). Hanya `estafet` yang didukung v1.
  String get wireValue => name;

  /// Memetakan nilai `mode` wire ke enum. Nilai tak dikenal jatuh ke [estafet].
  static KhatamGroupMode fromWire(String? value) {
    switch (value) {
      case 'bersama':
        return KhatamGroupMode.bersama;
      case 'estafet':
      default:
        return KhatamGroupMode.estafet;
    }
  }
}

/// Satu kelompok Khatam Bareng.
///
/// Angka `collectiveProgressPercent` adalah agregat kolektif — bukan angka
/// pribadi, dan tidak pernah dipakai untuk membandingkan antar grup
/// (`docs/khatam-group-ui.md` §2.10).
class KhatamGroup extends Equatable {
  final String id;
  final String name;
  final KhatamGroupMode mode;
  final DateTime targetDate;

  /// Jumlah anggota yang sudah tampak di UI (angka, bukan daftar).
  final int memberCount;

  /// Progres kolektif 0–100.
  final int collectiveProgressPercent;

  /// Grup yang lama tidak aktif. Grup arsip tetap tampil di bagian "Terarsip".
  final bool isArchived;

  /// Apakah pengguna saat ini adalah host grup.
  final bool isHost;

  /// Apakah grup sudah **dimulai** host.
  ///
  /// Selama `false`, grup masih di ruang tunggu (lobby): belum ada giliran atau
  /// progres berjalan, yang tampil hanyalah undangan — QR, kode unik, dan
  /// daftar anggota yang sudah bergabung — sampai host menekan **Start**.
  final bool isStarted;

  /// Daftar anggota grup (`docs/api-contract.md` §3.20.0).
  ///
  /// Berisi **roster penuh** pada `GET /groups/me`, `GET /groups/{id}`, dan
  /// `GET /groups/history/{id}`. Pada kartu ringkasan arsip (§3.20.15) ia hanya
  /// **cuplikan (maks. 5)** untuk tumpukan avatar — di sana [memberCount]-lah
  /// yang menjadi acuan jumlah total, bukan panjang daftar ini.
  final List<KhatamGroupMember> members;

  const KhatamGroup({
    required this.id,
    required this.name,
    required this.mode,
    required this.targetDate,
    required this.memberCount,
    required this.collectiveProgressPercent,
    this.isArchived = false,
    this.isHost = false,
    this.isStarted = true,
    this.members = const [],
  });

  /// Sisa hari menuju tanggal target. Tidak pernah negatif.
  int get daysRemaining {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(targetDate.year, targetDate.month, targetDate.day);
    final diff = target.difference(today).inDays;
    return diff < 0 ? 0 : diff;
  }

  /// Grup sudah tuntas — progres kolektif menyentuh 100%.
  bool get isComplete => collectiveProgressPercent >= 100;

  /// Kabar hari tersisa untuk ditampilkan di Detail.
  ///
  /// Saat [daysRemaining] nol teksnya jadi netral — "0 hari lagi" terdengar
  /// seperti kesalahan, bukan keadaan. Grup yang tuntas dibedakan dari yang
  /// cuma lewat target.
  String get remainingDaysLabel {
    if (daysRemaining > 0) return '$daysRemaining hari lagi';
    return isComplete ? 'sudah tuntas' : 'lewat target';
  }

  KhatamGroup copyWith({
    String? name,
    KhatamGroupMode? mode,
    DateTime? targetDate,
    int? memberCount,
    int? collectiveProgressPercent,
    bool? isArchived,
    bool? isHost,
    bool? isStarted,
    List<KhatamGroupMember>? members,
  }) {
    return KhatamGroup(
      id: id,
      name: name ?? this.name,
      mode: mode ?? this.mode,
      targetDate: targetDate ?? this.targetDate,
      memberCount: memberCount ?? this.memberCount,
      collectiveProgressPercent:
          collectiveProgressPercent ?? this.collectiveProgressPercent,
      isArchived: isArchived ?? this.isArchived,
      isHost: isHost ?? this.isHost,
      isStarted: isStarted ?? this.isStarted,
      members: members ?? this.members,
    );
  }

  @override
  List<Object?> get props => [
    id,
    name,
    mode,
    targetDate,
    memberCount,
    collectiveProgressPercent,
    isArchived,
    isHost,
    isStarted,
    members,
  ];
}
