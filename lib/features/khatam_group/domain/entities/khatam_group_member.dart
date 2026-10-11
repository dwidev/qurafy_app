import 'package:equatable/equatable.dart';

/// Status keanggotaan satu anggota grup (`docs/api-contract.md` §3.20.0).
///
/// `active` = anggota penuh; `pending` = sudah diundang tetapi belum menerima.
enum GroupMemberStatus {
  active('Aktif'),
  pending('Menunggu');

  const GroupMemberStatus(this.label);

  /// Label UI status keanggotaan.
  final String label;

  String get wireValue => name;

  /// Memetakan nilai `membershipStatus` wire ke enum. Nilai tak dikenal /
  /// absen jatuh ke [active] — payload lama tak punya field ini dan anggota
  /// umumnya memang sudah aktif.
  static GroupMemberStatus fromWire(String? value) {
    switch (value) {
      case 'pending':
        return GroupMemberStatus.pending;
      case 'active':
      default:
        return GroupMemberStatus.active;
    }
  }
}

/// Anggota satu kelompok Khatam Bareng (dummy).
///
/// Anggota tanpa consent **tidak** menampilkan angka apa pun — bukan `0`, bukan
/// progres palsu. UI wajib menyembunyikannya di balik label "Tersembunyi"
/// (`docs/khatam-group-ui.md` §2.2). Karena itu [progressPercent] bertipe
/// nullable: `null` berarti tidak boleh ditampilkan.
class KhatamGroupMember extends Equatable {
  final String id;
  final String name;

  /// URL foto profil, atau `null` bila pengguna belum punya foto
  /// (`docs/api-contract.md` §3.20.0). `null` bukan kesalahan — UI menampilkan
  /// avatar inisial. URL ini bukan milik layanan ini; langsung dipakai di
  /// widget gambar.
  final String? image;

  final bool isHost;

  /// `true` untuk anggota yang sedang login (diri pengguna). Dipakai layar
  /// Detail untuk mengenali giliran pribadi: slot dengan pemegang ini-lah yang
  /// ditampilkan sebagai "gilurnya kamu", bukan slot siapa pun yang kebetulan
  /// sedang berjalan.
  final bool isMe;

  /// Consent visibilitas progres. **Bawaan tampil** (`true`) per kontrak
  /// §3.20.0 — anggota dapat menyembunyikannya kemudian.
  final bool hasConsent;

  /// Progres pribadi 0–100. Hanya bermakna saat [hasConsent] `true`.
  final int? progressPercent;

  /// Status keanggotaan: penuh ([GroupMemberStatus.active]) atau masih
  /// menunggu penerimaan ([GroupMemberStatus.pending]).
  final GroupMemberStatus membershipStatus;

  const KhatamGroupMember({
    required this.id,
    required this.name,
    this.image,
    required this.isHost,
    required this.hasConsent,
    this.isMe = false,
    this.progressPercent,
    this.membershipStatus = GroupMemberStatus.active,
  });

  /// `true` bila anggota masih menunggu menerima undangan.
  bool get isPending => membershipStatus == GroupMemberStatus.pending;

  /// Progres yang boleh ditampilkan UI, atau `null` **hanya** bila angka harus
  /// disembunyikan dari penonton ini.
  ///
  /// Aturan:
  /// - **Diri sendiri** ([isMe] `true`): selalu dapat angka — kita tahu progres
  ///   sendiri; consent hanya menyembunyikannya dari **orang lain**, bukan dari
  ///   kita.
  /// - **Host** ([viewerIsHost] `true`): selalu dapat angka. Bila server tak
  ///   mengirimnya (`progressPercent` `null`), tampil `0` — bukan blur.
  /// - **Lainnya dengan consent** ([hasConsent] `true`): angka tampil apa
  ///   adanya; `null` juga jatuh ke `0`.
  /// - **Lainnya tanpa consent**: `null` → UI menampilkannya sebagai
  ///   "Tersembunyi" (blur). Angka aslinya tak pernah dibocorkan.
  ///
  /// Jadi `null` di sini **hanya** menandai "sembunyikan dari penonton ini",
  /// bukan "server tak punya angka".
  int? visibleProgress({bool viewerIsHost = false}) {
    if (!isMe && !viewerIsHost && !hasConsent) return null;
    return progressPercent ?? 0;
  }

  /// Salinan dengan sebagian field diganti.
  ///
  /// [image] memakai pola getter supaya `null` bisa dikirim eksplisit tanpa
  /// tertukar dengan "tak diisi":
  ///
  /// - `image` **diisi** → ambil nilainya, termasuk bila hasilnya `null`
  ///   (foto dicabut/dihapus).
  /// - `image` **tidak diisi** + [clearImage] `true` → kosongkan foto.
  /// - `image` **tidak diisi** + [clearImage] `false` → pertahankan foto lama.
  ///
  /// Getter yang diisi **menang** atas [clearImage]; tanpa aturan ini,
  /// [clearImage] `true` akan membuang nilai yang justru baru diterima dari
  /// server.
  KhatamGroupMember copyWith({
    bool? isMe,
    GroupMemberStatus? membershipStatus,
    String? Function()? image,
    bool clearImage = false,
  }) {
    return KhatamGroupMember(
      id: id,
      name: name,
      image: image != null
          ? image()
          : (clearImage ? null : this.image),
      isHost: isHost,
      hasConsent: hasConsent,
      isMe: isMe ?? this.isMe,
      progressPercent: progressPercent,
      membershipStatus: membershipStatus ?? this.membershipStatus,
    );
  }

  /// Inisial 1–2 huruf dari [name] untuk avatar bulat. Murni teks — tidak
  /// menyentuh Flutter, jadi tetap aman di lapisan domain.
  String get initials {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) {
      final word = parts.first;
      return (word.length >= 2 ? word.substring(0, 2) : word).toUpperCase();
    }
    return (parts.first[0] + parts[1][0]).toUpperCase();
  }

  /// Urutan roster yang disepakati: **host selalu di depan**, sisanya menjaga
  /// urutan masukan. Diterapkan di daftar anggota lobby & Detail.
  static List<KhatamGroupMember> hostsFirst(
    List<KhatamGroupMember> members,
  ) => [...members]..sort(
    (a, b) => (a.isHost ? 0 : 1).compareTo(b.isHost ? 0 : 1),
  );

  @override
  List<Object?> get props => [
    id,
    name,
    image,
    isHost,
    isMe,
    hasConsent,
    progressPercent,
    membershipStatus,
  ];
}
