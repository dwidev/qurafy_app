import 'package:equatable/equatable.dart';

/// Anggota satu kelompok Khatam Bareng (dummy).
///
/// Anggota tanpa consent **tidak** menampilkan angka apa pun — bukan `0`, bukan
/// progres palsu. UI wajib menyembunyikannya di balik label "Tersembunyi"
/// (`docs/khatam-group-ui.md` §2.2). Karena itu [progressPercent] bertipe
/// nullable: `null` berarti tidak boleh ditampilkan.
class KhatamGroupMember extends Equatable {
  final String id;
  final String name;
  final bool isHost;

  /// `true` untuk anggota yang sedang login (diri pengguna). Dipakai layar
  /// Detail untuk mengenali giliran pribadi: slot dengan pemegang ini-lah yang
  /// ditampilkan sebagai "giliranmu", bukan slot siapa pun yang kebetulan
  /// sedang berjalan.
  final bool isMe;

  /// Consent visibilitas progres. Bawaan mati (`docs` §10).
  final bool hasConsent;

  /// Progres pribadi 0–100. Hanya bermakna saat [hasConsent] `true`.
  final int? progressPercent;

  const KhatamGroupMember({
    required this.id,
    required this.name,
    required this.isHost,
    required this.hasConsent,
    this.isMe = false,
    this.progressPercent,
  });

  /// Progres yang boleh ditampilkan UI, atau `null` bila harus "Tersembunyi".
  ///
  /// **Pengecualian host:** bila [viewerIsHost] `true`, angka ditampilkan apa
  /// adanya tanpa digerbangi consent — host berhak melihat progres seluruh
  /// anggotanya. Non-host tetap tunduk: tanpa consent → `null` ("Tersembunyi").
  ///
  /// Catatan: ini hanya melepas gerbang *klien*. Angka tetap `null` bila backend
  /// tidak mengirimkannya (kontrak §3.20.0 mengirim `null` untuk tanpa consent);
  /// pengecualian host idealnya juga ditegakkan di sisi server.
  int? visibleProgress({bool viewerIsHost = false}) =>
      (viewerIsHost || hasConsent) ? progressPercent : null;

  KhatamGroupMember copyWith({bool? isMe}) {
    return KhatamGroupMember(
      id: id,
      name: name,
      isHost: isHost,
      hasConsent: hasConsent,
      isMe: isMe ?? this.isMe,
      progressPercent: progressPercent,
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

  @override
  List<Object?> get props => [
    id,
    name,
    isHost,
    isMe,
    hasConsent,
    progressPercent,
  ];
}
