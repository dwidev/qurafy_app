import 'package:equatable/equatable.dart';

import 'khatam_group_member.dart';

/// Mode kelompok Khatam Bareng.
///
/// Mode terkunci setelah grup dibuat — tidak ada aksi ganti mode di UI
/// (`docs/khatam-group-ui.md` §2.4). Enum ini murni untuk tampilan; wire-nya
/// kelak berasal dari server.
enum KhatamGroupMode {
  estafet('Estafet', 'Bacaan dibagi rata, dibaca bergiliran.'),
  bersama('Khatam Bersama', 'Satu bagian yang sama, dibaca bersama.');

  const KhatamGroupMode(this.label, this.description);

  /// Label badge yang tampil di kartu & header.
  final String label;

  /// Deskripsi singkat di sheet buat grup.
  final String description;
}

/// Satu kelompok Khatam Bareng (dummy).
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

  /// Rentang target — hanya bermakna untuk mode [KhatamGroupMode.bersama].
  /// Di mode Estafet nilainya `null` (porsi otomatis khatam penuh).
  final String? targetRange;

  /// Apakah pengguna saat ini adalah host grup.
  final bool isHost;

  /// Apakah grup sudah **dimulai** host.
  ///
  /// Selama `false`, grup masih di ruang tunggu (lobby): belum ada giliran atau
  /// progres berjalan, yang tampil hanyalah undangan — QR, kode unik, dan
  /// daftar anggota yang sudah bergabung — sampai host menekan **Start**.
  final bool isStarted;

  /// Cuplikan anggota untuk tumpukan avatar di kartu daftar. Hanya sebagian
  /// anggota (mis. 5 pertama) — bukan seluruh daftar, dan tidak dipakai untuk
  /// apa pun selain menampilkan siapa saja yang ada di grup.
  final List<KhatamGroupMember> previewMembers;

  const KhatamGroup({
    required this.id,
    required this.name,
    required this.mode,
    required this.targetDate,
    required this.memberCount,
    required this.collectiveProgressPercent,
    this.isArchived = false,
    this.targetRange,
    this.isHost = false,
    this.isStarted = true,
    this.previewMembers = const [],
  });

  /// Sisa hari menuju tanggal target. Tidak pernah negatif.
  int get daysRemaining {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(targetDate.year, targetDate.month, targetDate.day);
    final diff = target.difference(today).inDays;
    return diff < 0 ? 0 : diff;
  }

  KhatamGroup copyWith({
    String? name,
    KhatamGroupMode? mode,
    DateTime? targetDate,
    int? memberCount,
    int? collectiveProgressPercent,
    bool? isArchived,
    String? targetRange,
    bool? isHost,
    bool? isStarted,
    List<KhatamGroupMember>? previewMembers,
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
      targetRange: targetRange ?? this.targetRange,
      isHost: isHost ?? this.isHost,
      isStarted: isStarted ?? this.isStarted,
      previewMembers: previewMembers ?? this.previewMembers,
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
    targetRange,
    isHost,
    isStarted,
    previewMembers,
  ];
}
