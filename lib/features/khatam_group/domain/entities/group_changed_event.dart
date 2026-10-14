import 'package:equatable/equatable.dart';

import 'khatam_group.dart';

/// Jenis perubahan pada grup Khatam Bareng.
///
/// Dibedakan supaya pendengar yang butuh reaksi spesifik (mis. hanya saat
/// keluar grup, atau hanya saat progres kolektif berubah) bisa menyaring tanpa
/// menebak-nebak dari `groupId`/`group` yang mungkin kosong.
enum GroupChangeKind {
  /// Grup baru dibuat (`POST /groups`).
  created,

  /// Bergabung lewat kode atau menerima undangan.
  joined,

  /// Keluar dari grup (`DELETE /groups/{id}/membership`).
  left,

  /// Nama / tanggal target berubah (`PATCH /groups/{id}`).
  updated,

  /// Grup mulai berjalan (`POST /groups/{id}/start`).
  started,

  /// Grup dihapus permanen oleh host.
  deleted,

  /// Grup arsip dipulihkan.
  restored,

  /// Progres kolektif berubah karena sesi bacaan baru dicatat.
  progressChanged,
}

/// Kabar "grup berubah" untuk pendengar lintas layar (mis. kartu Khatam Bareng
/// di dashboard Home).
///
/// Dipancarkan oleh `KhatamGroupRepositoryImpl` **di dalam method mutasi**,
/// setelah server mengonfirmasi perubahan — jadi pendengar hanya menerima kabar
/// yang benar-benar sudah tersimpan, bukan niat perubahan.
///
/// Sengaja membawa [group] lengkap bila server mengembalikannya, supaya
/// pendengar bisa memperbarui tampilan tanpa memanggil ulang API. Untuk
/// kejadian di mana server tidak mengembalikan grup ([GroupChangeKind.left],
/// [GroupChangeKind.deleted]) hanya [groupId] yang terisi.
class GroupChangedEvent extends Equatable {
  final GroupChangeKind kind;

  /// Grup yang terpengaruh. `null` hanya bila pemanggil tidak menyertakannya.
  final String? groupId;

  /// Bentuk grup terbaru dari server, bila ada.
  final KhatamGroup? group;

  /// Progres kolektif terbaru, khusus [GroupChangeKind.progressChanged].
  final int? collectiveProgressPercent;

  const GroupChangedEvent({
    required this.kind,
    this.groupId,
    this.group,
    this.collectiveProgressPercent,
  });

  @override
  List<Object?> get props => [kind, groupId, group, collectiveProgressPercent];
}
