import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../domain/entities/khatam_group.dart';
import '../../../domain/entities/khatam_relay_slot.dart';
import '../group_dummy_data.dart';
import 'group_detail_state.dart';

/// Cubit lokal untuk Detail grup — memuat data contoh by id, tanpa API.
///
/// Dipakai bersama oleh layar Detail (Estafet/Bersama) dan Papan giliran.
class GroupDetailCubit extends Cubit<GroupDetailState> {
  GroupDetailCubit(this.groupId, {KhatamGroup? seed})
    : _seedGroup = seed,
      super(const GroupDetailState());

  final String groupId;

  /// Grup yang sudah dipegang pemanggil (mis. grup baru saja dibuat di tab
  /// "Bareng", yang belum ada di data contoh). Bila ada, [load] memakainya
  /// apa adanya, bukan mencari ulang berdasarkan [groupId].
  final KhatamGroup? _seedGroup;

  /// Memuat detail grup. Bila id tidak dikenal dan tidak ada [seedGroup], jatuh
  /// ke grup Estafet contoh supaya layar tetap bisa dibuka saat demo lewat deep
  /// link.
  ///
  /// Bila pemuatan gagal, layar menampilkan pesan galat + tombol "Coba lagi"
  /// (lihat [retry]) ketimbang kerangka memuat yang menggantung selamanya.
  void load() {
    emit(const GroupDetailState(isLoading: true));

    // Keadaan galat dipaksa oleh tombol debug demo: berhenti di sini tanpa
    // menyentuh data contoh.
    if (GroupDummyData.detailScenario == GroupDetailScenario.error) {
      emit(
        const GroupDetailState(
          isLoading: false,
          error: 'Gagal memuat detail grup. Periksa koneksimu lalu coba lagi.',
        ),
      );
      return;
    }

    try {
      final base =
          _seedGroup ??
          GroupDummyData.findGroup(groupId) ??
          GroupDummyData.estafetGroup;
      // Skenario debug bisa mengganti grup (target lewat, khatam berhasil,
      // arsip, ruang tunggu). Saat normal, grup apa adanya yang dipakai.
      final group = GroupDummyData.groupForDetailScenario(base);
      final isEstafet = group.mode == KhatamGroupMode.estafet;
      final scenarioSlots = GroupDummyData.relaySlotsForDetailScenario();

      emit(
        GroupDetailState(
          isLoading: false,
          group: group,
          // Grup yang belum berjalan (ruang tunggu) menampilkan daftar anggota
          // yang sudah bergabung. Untuk grup yang dipegang pemanggil, pakai
          // `previewMembers`-nya (roster ruang tunggu); jika tidak ada, jatuh ke
          // roster contoh.
          members: group.isStarted
              ? (_seedGroup != null
                    ? group.previewMembers
                    : GroupDummyData.membersFor(group.mode))
              : (_seedGroup != null && group.previewMembers.isNotEmpty
                    ? group.previewMembers
                    : GroupDummyData.lobbyMembers),
          relaySlots: isEstafet && group.isStarted
              ? (scenarioSlots ?? GroupDummyData.relaySlots)
              : const [],
          bersamaToday: isEstafet || !group.isStarted
              ? null
              : GroupDummyData.bersamaToday,
          bersamaAggregate: isEstafet || !group.isStarted
              ? null
              : GroupDummyData.bersamaAggregate,
        ),
      );
    } catch (_) {
      emit(
        const GroupDetailState(
          isLoading: false,
          error: 'Gagal memuat detail grup. Periksa koneksimu lalu coba lagi.',
        ),
      );
    }
  }

  /// Coba lagi memuat detail grup setelah galat.
  void retry() => load();

  /// Memulai grup dari ruang tunggu (lobby).
  ///
  /// Menandai grup sebagai sudah berjalan dan menyiapkan papan sesuai mode —
  /// sama seperti [load] untuk grup yang sudah aktif. Setelah ini, layar
  /// berpindah dari lobby ke Detail grup.
  void start() {
    final group = state.group;
    if (group == null) return;
    final started = group.copyWith(isStarted: true);
    final isEstafet = started.mode == KhatamGroupMode.estafet;
    // Grup buatan pengguna memakai anggota ruang tunggu apa adanya; grup contoh
    // memakai roster lengkap sesuai mode.
    final roster = _seedGroup != null
        ? GroupDummyData.lobbyMembers
        : GroupDummyData.membersFor(started.mode);
    emit(
      state.copyWith(
        group: started,
        members: roster,
        relaySlots: isEstafet ? GroupDummyData.relaySlots : const [],
        bersamaToday: isEstafet ? null : GroupDummyData.bersamaToday,
        bersamaAggregate: isEstafet ? null : GroupDummyData.bersamaAggregate,
      ),
    );
  }

  /// Mengambil porsi relay yang masih terbuka. Setelah diambil, papan dimuat
  /// ulang dan porsi tidak lagi menampilkan tombol relay.
  void takeRelay(String slotId) {
    // Nama pemegang porsi = nama anggota yang bertanda `isMe`, supaya pengenal
    // giliran pribadi di UI tetap sinkron (bukan string 'Kamu' yang lepas).
    String? myName;
    for (final m in state.members) {
      if (m.isMe) {
        myName = m.name;
        break;
      }
    }
    final slots = state.relaySlots;
    final updated = [
      for (final slot in slots)
        if (slot.id == slotId)
          slot.copyWith(
            status: RelayStatus.running,
            holderName: myName ?? slot.holderName,
            isOpenForRelay: false,
          )
        else
          slot,
    ];
    emit(state.copyWith(relaySlots: updated));
  }

  /// Sakelar visibilitas kemajuan.
  void toggleVisibility() {
    emit(state.copyWith(visibilityOn: !state.visibilityOn));
  }

  /// Memulihkan grup arsip → kembali aktif dan riwayat tetap utuh.
  void restore() {
    final group = state.group;
    if (group == null) return;
    emit(state.copyWith(group: group.copyWith(isArchived: false)));
  }

  /// Mengubah nama grup. Dipakai layar Pengaturan grup.
  ///
  /// Nama kosong diabaikan — pemanggil (UI) sudah menjaga kolom tak boleh
  /// kosong sebelum memanggil ini.
  void rename(String name) {
    final group = state.group;
    final trimmed = name.trim();
    if (group == null || trimmed.isEmpty) return;
    emit(state.copyWith(group: group.copyWith(name: trimmed)));
  }

  /// Mengubah tanggal target grup. Dipakai layar Pengaturan grup.
  void changeTargetDate(DateTime date) {
    final group = state.group;
    if (group == null) return;
    emit(state.copyWith(group: group.copyWith(targetDate: date)));
  }

  /// Menutup undangan grup — anggota baru tak bisa bergabung lagi.
  ///
  /// Grup tetap berjalan; hanya penerimaan anggotanya yang dihentikan. Dipakai
  /// tombol "Stop undangan" di layar Kelola undangan.
  void stopInvite() {
    if (state.inviteClosed) return;
    emit(state.copyWith(inviteClosed: true));
  }

  /// Membuka undangan kembali — kebalikan [stopInvite].
  void reopenInvite() {
    if (!state.inviteClosed) return;
    emit(state.copyWith(inviteClosed: false));
  }
}
