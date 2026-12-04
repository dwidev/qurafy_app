import '../entities/group_changed_event.dart';
import '../entities/group_invitation.dart';
import '../entities/group_invite.dart';
import '../entities/group_session_created_result.dart';
import '../entities/group_user.dart';
import '../entities/khatam_group.dart';
import '../entities/khatam_group_analytics.dart';
import '../entities/khatam_group_archive_summary.dart';
import '../entities/khatam_group_member.dart';
import '../entities/khatam_relay_slot.dart';
import '../../../khatam/domain/entities/reading_source.dart';
import '../../../quran/domain/entities/position.dart';
import '../../../khatam/domain/entities/reading_session.dart';
import '../../../khatam/domain/entities/khatam_schedule_share_summary.dart';

/// Parameter pembuatan grup (`docs/api-contract.md` §3.20.2).
class CreateGroupParams {
  final String name;
  final String targetDate; // YYYY-MM-DD

  /// Nama **IANA** zona rumah pengguna (mis. `Asia/Jakarta`), disimpan permanen
  /// sebagai zona grup. Bukan singkatan/offset (`WIB`, `GMT+7`). Default
  /// `Asia/Jakarta` meniru default server bila kosong.
  final String timezone;

  final List<String> inviteUserIds;

  /// Jadwal mulai (`YYYY-MM-DD`) atau `null` = hari ini. Tanggal ke depan
  /// mengunci grup sampai tanggal itu lalu mulai otomatis (§3.20.2).
  final String? startDate;

  /// `true` = yang diundang langsung jadi anggota aktif (tanpa ACC).
  final bool autoJoin;

  /// Titik mulai bacaan dari juz (1–29). `null` bila memakai [startSurah] atau
  /// khatam penuh. Mengisi keduanya ditolak server (§3.20.2).
  final int? startJuz;

  /// Titik mulai bacaan dari surah (1–78, maks An-Naba), selalu ayat 1.
  final int? startSurah;

  const CreateGroupParams({
    required this.name,
    required this.targetDate,
    this.timezone = 'Asia/Jakarta',
    this.inviteUserIds = const [],
    this.startDate,
    this.autoJoin = false,
    this.startJuz,
    this.startSurah,
  });
}

/// Parameter pencatatan sesi bacaan grup (`docs/api-contract.md` §3.20.20).
class CreateGroupReadingSessionParams {
  final String groupId;
  final String slotId;
  final Position start;
  final Position? end;
  final DateTime startedAt;
  final DateTime endedAt;
  final int durationSeconds;
  final String? requestId;

  /// `app` atau `physical` (`docs/api-contract.md` §3.20.20).
  final ReadingSource readingSource;

  const CreateGroupReadingSessionParams({
    required this.groupId,
    required this.slotId,
    required this.start,
    this.end,
    required this.startedAt,
    required this.endedAt,
    required this.durationSeconds,
    this.requestId,
    this.readingSource = ReadingSource.app,
  });
}

/// Parameter gabung grup (`docs/api-contract.md` §3.20.8).
class JoinGroupParams {
  final String code;

  /// `keep` (bawaan) | `pause`. `pause` memakai kuota jeda paket.
  final String personalPlanAction;

  const JoinGroupParams({required this.code, this.personalPlanAction = 'keep'});
}

/// Parameter pembaruan grup (`docs/api-contract.md` §3.20.9). Kirim hanya yang
/// berubah; `mode` tidak boleh ada di sini.
class UpdateGroupParams {
  final String groupId;
  final String? name;
  final String? targetDate; // YYYY-MM-DD

  const UpdateGroupParams({required this.groupId, this.name, this.targetDate});
}

/// Hasil gabung grup — `group` + `portionsRecalculated` (`§3.20.8`).
///
/// `portionsRecalculated` berada di dalam `data`, bersaudara dengan `group`.
class JoinGroupResult {
  final KhatamGroup group;
  final bool portionsRecalculated;

  const JoinGroupResult({
    required this.group,
    required this.portionsRecalculated,
  });
}

/// Detail satu grup: `group` + `members` + potongan `relaySlots` + `mySlot` +
/// `openRelayCount` (`docs/api-contract.md` §3.20.3).
///
/// **Bagian terbuka TIDAK dikirim di sini.** Detail hanya membawa angka total
/// [openRelayCount] untuk badge; daftar bagian terbuka dirender 100% dari
/// §3.20.4 (`relay-slots?status=open`, berpaginasi).
class GroupDetail {
  final KhatamGroup group;
  final List<KhatamGroupMember> members;

  /// Potongan giliran (urut kronologis): satu giliran pemanggil + giliran
  /// berikutnya milik siapa pun (total ~5). Dasar daftar "Giliran berikutnya".
  final List<KhatamRelaySlot> relaySlots;

  /// Giliran pemanggil paling awal pada/setelah hari ini, atau `null` bila tak
  /// ada (termasuk saat lobby). **Selalu hadir** di JSON (§3.20.3) — dipakai
  /// untuk menandai giliran aktif, bukan lagi sumber tumpukan kartu.
  final KhatamRelaySlot? mySlot;

  /// SELURUH giliran pemanggil yang belum tuntas dengan `date <= hari ini`, urut
  /// tanggal menaik (§3.20.3 `mySlots`) — sumber tumpukan kartu "Giliranku".
  /// `[]` bila tak ada.
  final List<KhatamRelaySlot> mySlots;

  final int openRelayCount;

  /// `true` bila tombol "Susun ulang" aman ditampilkan (§3.20.3
  /// `canRegenerateRelay`): pemanggil **host**, grup **sudah berjalan**, dan ada
  /// porsi terbuka pada tanggal **> hari ini**. Selain itu `false` (termasuk
  /// non-host dan saat lobby). Diambil langsung dari server — UI tak menebak.
  final bool canRegenerateRelay;

  const GroupDetail({
    required this.group,
    required this.members,
    required this.relaySlots,
    required this.openRelayCount,
    this.canRegenerateRelay = false,
    this.mySlot,
    this.mySlots = const [],
  });
}

/// Halaman papan giliran penuh (`docs/api-contract.md` §3.20.4).
class RelaySlotPage {
  final List<KhatamRelaySlot> slots;
  final int page;
  final int limit;
  final int totalItems;
  final int totalPages;
  final bool hasNextPage;

  /// Ringkasan agregat **seluruh** grup (tak mengikuti filter/halaman), atau
  /// `null` bila backend belum menyediakannya.
  final RelaySlotSummary? summary;

  const RelaySlotPage({
    required this.slots,
    required this.page,
    required this.limit,
    required this.totalItems,
    required this.totalPages,
    required this.hasNextPage,
    this.summary,
  });
}

/// Ringkasan agregat papan giliran (`docs/api-contract.md` §3.20.4 `summary`).
///
/// Dihitung atas SELURUH porsi grup — tidak mengikuti `status`/`date`/`mine`/
/// `sort` maupun halaman — supaya header papan ("20 bagian · 20 selesai")
/// tetap benar walau klien hanya memuat satu halaman.
class RelaySlotSummary {
  final int totalSlots;
  final int doneSlots;
  final int openSlots;

  const RelaySlotSummary({
    required this.totalSlots,
    required this.doneSlots,
    required this.openSlots,
  });
}

/// Detail riwayat grup: `group` + `members` + `summary` (`§3.20.16`).
class GroupHistoryDetail {
  final KhatamGroup group;
  final List<KhatamGroupMember> members;
  final KhatamGroupArchiveSummary summary;

  const GroupHistoryDetail({
    required this.group,
    required this.members,
    required this.summary,
  });
}

/// Kontrak data Khatam Bareng — satu method per endpoint §3.20.
///
/// Return `Future<...>` murni (bukan `Either`); pemetaan `Failure` dilakukan oleh
/// use case lewat `UseCase` (`core/usecase/usecase.dart`).
abstract class KhatamGroupRepository {
  /// `GET /groups/me` — grup aktif milik pemanggil, atau `null`.
  Future<KhatamGroup?> getMyGroup();

  /// `POST /groups` — buat grup (pemanggil jadi host).
  Future<KhatamGroup> createGroup(CreateGroupParams params);

  /// `GET /groups/{id}` — detail grup.
  Future<GroupDetail> getGroupDetail(String groupId);

  /// `GET /groups/{id}/relay-slots` — papan giliran penuh (berpaginasi).
  Future<RelaySlotPage> getGroupRelaySlots(
    String groupId, {
    int page = 1,
    int limit = 20,
    String status = 'all',
    String? date,
    bool mine = false,
    String sort = 'oldest',
  });

  /// `POST /groups/{id}/start` — mulai grup (host).
  ///
  /// `force: true` memaksa start meski masih ada anggota `pending` (mereka
  /// dihapus permanen oleh server, lihat §3.20.5). Tanpa `force`, server
  /// menolak dengan `409 GROUP_MEMBERS_PENDING`.
  ///
  /// `startNow: true` membuka kunci grup **berjadwal** dan mulai lebih awal
  /// dari `startDate` (server menggeser `start_date` ke hari ini). Diperlukan
  /// setelah menerima `409 GROUP_START_LOCKED`; bila grup tak terkunci nilainya
  /// diabaikan. `force` & `startNow` saling bebas (§3.20.5).
  Future<KhatamGroup> startGroup(
    String groupId, {
    bool force = false,
    bool startNow = false,
  });

  /// `POST /groups/{id}/relay-slots/{slotId}/take` — ambil porsi.
  Future<KhatamRelaySlot> takeRelaySlot(String groupId, String slotId);

  /// `POST /groups/{id}/relay-slots/regenerate` — bangun ulang papan (host).
  ///
  /// Menyusun ulang papan "besok ke depan" memakai anggota aktif terkini;
  /// porsi hari ini/lampau dan porsi `done` tak disentuh, sedangkan porsi
  /// besok+ berstatus `taken` ikut dibangun ulang. Mengembalikan [GroupDetail]
  /// terbaru (§3.20.3).
  Future<GroupDetail> regenerateGroupRelaySlots(String groupId);

  /// `GET /groups/{id}/invite` — info undangan (host).
  Future<GroupInvite> getGroupInvite(String groupId);

  /// `POST /groups/{id}/invite/close` — stop undangan (host).
  Future<GroupInvite> closeGroupInvite(String groupId);

  /// `POST /groups/{id}/invite/reopen` — buka lagi undangan (host).
  Future<GroupInvite> reopenGroupInvite(String groupId);

  /// `POST /groups/join` — gabung via kode.
  Future<JoinGroupResult> joinGroup(JoinGroupParams params);

  /// `PATCH /groups/{id}` — pengaturan grup (host).
  Future<KhatamGroup> updateGroup(UpdateGroupParams params);

  /// `PUT /groups/{id}/privacy` — set consent pemanggil.
  Future<bool> setGroupConsent(String groupId, bool visibilityOn);

  /// `DELETE /groups/{id}/membership` — keluar grup.
  Future<void> leaveGroup(String groupId);

  /// DELETE /groups/{id}?confirm=true — hapus grup permanen (host).
  Future<void> deleteGroup(String groupId);

  /// `POST /groups/{id}/restore` — pulihkan grup arsip.
  Future<KhatamGroup> restoreGroup(String groupId);

  /// `GET /groups/user-search` — cari pengguna untuk diundang.
  Future<List<GroupUser>> searchGroupUsers(
    String query, {
    Set<String> excludeIds = const {},
  });

  /// `GET /groups/invitations` — undangan pending untuk pemanggil (§3.20.19).
  ///
  /// Hanya undangan yang belum kedaluwarsa; boleh berupa daftar kosong.
  Future<List<GroupInvitation>> getMyInvitations();

  /// `POST /groups/{id}/invitations/accept` — terima undangan pending.
  ///
  /// Mengembalikan `Group` dari sudut pandang penerima (kini `active`).
  Future<KhatamGroup> acceptGroupInvitation(String groupId);

  /// `POST /groups/{id}/invitations/reject` — tolak undangan pending (204).
  Future<void> rejectGroupInvitation(String groupId);

  /// `GET /groups/{id}/analytics` — analitik grup.
  ///
  /// [month] & [year] opsional — dipakai layar kalender untuk memuat bulan lain
  /// (§3.20.14 `?month=&year=`); `null` = bulan berjalan (bawaan server).
  Future<KhatamGroupAnalytics> getGroupAnalytics(
    String groupId, {
    int? month,
    int? year,
    String? weekStart,
  });

  /// `GET /groups/{id}/analytics/relay/{userId}` — rincian bacaan satu anggota.
  ///
  /// Read-only; dipanggil saat kartu anggota di-tap di layar Analitik
  /// (§3.20.14). Gerbang consent ditentukan server: anggota biasa melihat
  /// `readings: []` + angka 0 bila target tanpa consent, kecuali host/diri
  /// sendiri.
  Future<KhatamMemberRelayAnalytics> getMemberRelayAnalytics(
    String groupId,
    String userId,
  );

  /// `GET /groups/history` — riwayat grup (daftar).
  Future<List<KhatamGroupArchiveSummary>> getGroupHistory();

  /// `GET /groups/history/{id}` — detail riwayat grup.
  Future<GroupHistoryDetail> getGroupHistoryDetail(String groupId);

  /// `POST /groups/{id}/sessions` — catat satu sesi bacaan grup.
  ///
  /// Mengembalikan [GroupSessionCreatedResult]: sesi, porsi terkini, dan
  /// progres kolektif. Hasil juga disiarkan via [onGroupSessionCreated].
  Future<GroupSessionCreatedResult> createGroupReadingSession(
    CreateGroupReadingSessionParams params,
  );

  /// `GET /groups/{groupId}/relay-slots/{slotId}/sessions` — daftar sesi satu
  /// porsi estafet (§3.20.22). Bentuk response sama dengan personal.
  Future<List<ReadingSession>> getGroupReadingSessions(
    String groupId,
    String slotId,
  );

  /// `GET /groups/:groupId/relay-slots/:slotId/share` — ringkasan satu porsi
  /// untuk kartu bagikan (§3.20.23).
  Future<KhatamScheduleShareSummary> getRelaySlotShareSummary(
    String groupId,
    String slotId,
  );

  /// Siaran "sesi baru dibuat" lintas layar. Pendengar boleh memperbarui UI
  /// tanpa memanggil ulang API.
  Stream<GroupSessionCreatedResult> get onGroupSessionCreated;

  /// Siaran "grup berubah" lintas layar: dibuat, digabung, ditinggalkan,
  /// diperbarui, dimulai, dihapus, dipulihkan, atau progres kolektifnya naik.
  ///
  /// Dipancarkan di dalam method mutasi setelah server mengonfirmasi, sehingga
  /// pendengar (mis. dashboard Home) bisa menyegarkan diri tanpa polling dan
  /// tanpa mengetahui bloc mana yang melakukan perubahan.
  Stream<GroupChangedEvent> get onGroupChanged;
}
