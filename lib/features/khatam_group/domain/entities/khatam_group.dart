import 'package:equatable/equatable.dart';

import 'khatam_group_member.dart';

/// Mode kelompok Khatam Bareng.
///
/// Mode terkunci setelah grup dibuat — tidak ada aksi ganti mode di UI
/// (`docs/khatam-group-ui.md` §2.4). v1 hanya mendukung [estafet]; mode
/// [bersama] ditunda (`docs/khatam-group-implementation-roadmap.md` §4).
enum KhatamGroupMode {
  estafet('Estafet', 'Bacaan dibagi rata — tiap orang bagiannya sendiri.'),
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

/// Status siklus hidup grup — sumber kebenaran untuk "tuntas", bukan persentase.
///
/// `completed` berarti grup sudah berakhir (semua porsi tuntas atau targetDate
/// lewat). Grup `completed`/`archived` tidak muncul di `/groups/me`; keduanya
/// dibaca lewat riwayat.
enum KhatamGroupStatus {
  active,
  completed,
  archived;

  String get wireValue => name;

  /// Nilai tak dikenal / kosong jatuh ke [active] (perilaku lama).
  static KhatamGroupStatus fromWire(String? value) {
    switch (value) {
      case 'completed':
        return KhatamGroupStatus.completed;
      case 'archived':
        return KhatamGroupStatus.archived;
      case 'active':
      default:
        return KhatamGroupStatus.active;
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

  /// Status siklus hidup dari server (`docs/api-contract.md` §3.20.0).
  final KhatamGroupStatus status;

  /// Hari grup dijadwalkan mulai (TZ host), atau `null` bila host tidak memilih
  /// jadwal (bebas dimulai kapan saja). Bila [startDate] masih di depan, grup
  /// belum berjalan & terkunci — mulai otomatis saat tanggalnya tiba (§3.20.2).
  final DateTime? startDate;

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

  /// Grup berjadwal mulai otomatis pada [startDate] yang masih di depan; host
  /// **tidak boleh** memulai manual (§3.20.5, `409 GROUP_START_LOCKED`).
  /// Bawaan `false`.
  final bool isStartLocked;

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
    this.status = KhatamGroupStatus.active,
    this.startDate,
    required this.memberCount,
    required this.collectiveProgressPercent,
    this.isArchived = false,
    this.isHost = false,
    this.isStarted = true,
    this.isStartLocked = false,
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

  /// Grup sudah berakhir — status server `completed`.
  ///
  /// Bukan turunan persentase: grup bisa ditutup saat targetDate lewat dengan
  /// porsi belum 100% (D5). Persentase hanya untuk tampilan.
  bool get isComplete => status == KhatamGroupStatus.completed;

  /// Grup tidak lagi menerima aksi tulis/keluar.
  bool get isReadOnly => status != KhatamGroupStatus.active;

  /// Pemanggil benar-benar host grup ini.
  ///
  /// Memakai [isHost] sebagai sumber utama, tetapi juga menurunkannya dari
  /// roster: anggota dengan `isMe && isHost` adalah pemanggil sendiri sebagai
  /// host. Berguna bila response Detail (§3.20.3) tak menyertakan `isHost` di
  /// level grup namun roster tetap memuatnya — tanpa ini, host akan tampak
  /// sebagai anggota biasa (progres anggota lain ikut terblur). Roster selalu
  /// ikut di Detail, jadi sinyal ini praktis tak pernah absen.
  bool get viewerIsHost => isHost || members.any((m) => m.isMe && m.isHost);

  /// Grup berjadwal mulai di hari yang belum tiba — belum berjalan & terkunci.
  ///
  /// Dipakai lobby untuk menyembunyikan tombol Start manual dan menggantinya
  /// dengan jadwal "mulai otomatis" (§3.20.2/§3.20.5).
  bool get startsInFuture {
    final start = startDate;
    if (start == null || isStarted) return false;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(start.year, start.month, start.day);
    return day.isAfter(today);
  }

  /// Kabar hari tersisa untuk ditampilkan di Detail.
  ///
  /// Saat [daysRemaining] nol teksnya jadi netral — "0 hari lagi" terdengar
  /// seperti kesalahan, bukan keadaan. Grup yang tuntas dibedakan dari yang
  /// cuma lewat target.
  String get remainingDaysLabel {
    if (daysRemaining > 0) return '$daysRemaining hari lagi';
    if (status == KhatamGroupStatus.completed) {
      return collectiveProgressPercent >= 100
          ? 'sudah tuntas'
          : 'sudah berakhir';
    }
    return 'lewat target';
  }

  KhatamGroup copyWith({
    String? name,
    KhatamGroupMode? mode,
    DateTime? targetDate,
    KhatamGroupStatus? status,
    DateTime? startDate,
    int? memberCount,
    int? collectiveProgressPercent,
    bool? isArchived,
    bool? isHost,
    bool? isStarted,
    bool? isStartLocked,
    List<KhatamGroupMember>? members,
  }) {
    return KhatamGroup(
      id: id,
      name: name ?? this.name,
      mode: mode ?? this.mode,
      targetDate: targetDate ?? this.targetDate,
      status: status ?? this.status,
      startDate: startDate ?? this.startDate,
      memberCount: memberCount ?? this.memberCount,
      collectiveProgressPercent:
          collectiveProgressPercent ?? this.collectiveProgressPercent,
      isArchived: isArchived ?? this.isArchived,
      isHost: isHost ?? this.isHost,
      isStarted: isStarted ?? this.isStarted,
      isStartLocked: isStartLocked ?? this.isStartLocked,
      members: members ?? this.members,
    );
  }

  @override
  List<Object?> get props => [
    id,
    name,
    mode,
    targetDate,
    status,
    startDate,
    memberCount,
    collectiveProgressPercent,
    isArchived,
    isHost,
    isStarted,
    isStartLocked,
    members,
  ];
}
