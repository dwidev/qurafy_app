import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../domain/entities/khatam_group.dart';
import '../group_dummy_data.dart';
import 'my_group_state.dart';

/// Skenario awal tab "Bareng" — murni untuk demo tanpa API.
///
/// Dipakai pemilih state agar tiga keadaan inti bisa dilihat langsung:
/// host yang baru membuat grup, anggota yang sudah tergabung, dan pengguna
/// yang belum punya grup sama sekali.
enum GroupScenario {
  /// Pengguna adalah anggota grup yang sudah berjalan.
  member,

  /// Pengguna belum punya grup — layar pembuka.
  empty,

  /// Pengguna adalah host yang baru membuat grup (grup masih kosong).
  newHost,

  /// Pengguna adalah **anggota** grup yang belum dimulai — menunggu di ruang
  /// tunggu sampai host menekan Start.
  memberWaiting,
}

/// Cubit lokal untuk tab "Bareng" — satu grup milik pengguna, tanpa API.
///
/// Satu orang hanya mengikuti satu grup, jadi tidak ada daftar. Cubit ini
/// memegang grup itu (bila ada) dan memberi jalan keluar masuk grup:
/// [setGroup], [joinByCode], dan [leaveGroup]. Saat lapisan data nyata hadir,
/// ganti pemanggilan [GroupDummyData] dengan use case.
class MyGroupCubit extends Cubit<MyGroupState> {
  MyGroupCubit({GroupScenario initial = GroupScenario.member})
    : _scenario = initial,
      super(const MyGroupState());

  /// Skenario awal yang menentukan isi pemuatan pertama. Bisa diganti lewat
  /// [useScenario] agar tiap keadaan bisa dilihat saat pengembangan.
  GroupScenario _scenario;

  /// Memuat grup milik pengguna. Menahan sebentar supaya keadaan loading benar
  /// benar terlihat, lalu mengisi sesuai skenario.
  Future<void> load() async {
    emit(MyGroupState(status: MyGroupStatus.loading, group: state.group));
    await Future<void>.delayed(const Duration(milliseconds: 450));
    if (isClosed) return;
    emit(_seedState(_scenario));
  }

  /// Ganti skenario lalu muat ulang — dipakai pemilih state demo.
  Future<void> useScenario(GroupScenario scenario) {
    _scenario = scenario;
    return load();
  }

  /// Ganti varian papan giliran Estafet lalu muat ulang — khusus demo.
  ///
  /// Hanya mengubah data contoh papan; grup dan tahapnya tetap.
  Future<void> useTurnScenario(GroupTurnScenario scenario) {
    GroupDummyData.turnScenario = scenario;
    return load();
  }

  /// Ganti keadaan layar Detail lalu muat ulang — khusus demo.
  ///
  /// Memaksa hal yang tak muncul dari data contoh biasa: galat, target lewat,
  /// khatam berhasil, arsip, dan ruang tunggu. Di produksi nilainya tetap
  /// [GroupDetailScenario.normal].
  Future<void> useDetailScenario(GroupDetailScenario scenario) {
    GroupDummyData.detailScenario = scenario;
    return load();
  }

  /// Dipakai tombol "coba lagi" pada keadaan error.
  Future<void> retry() => load();

  /// Menyimpan grup yang baru dibuat atau baru diikuti sebagai satu-satunya
  /// grup pengguna. Host yang membuat grup langsung menjadi host.
  void setGroup(KhatamGroup group) {
    emit(MyGroupState(status: MyGroupStatus.loaded, group: group));
  }

  /// Gabung lewat **kode unik** grup (mis. `GRP-8FA2-31KD`).
  ///
  /// Tanpa API, kode apa pun yang berformat benar dianggap sah dan memetakan
  /// ke grup contoh. Mengembalikan `null` bila kode tidak dikenali.
  KhatamGroup? joinByCode(String rawCode) {
    final code = rawCode.trim().toUpperCase();
    final group = GroupDummyData.groupForCode(code);
    if (group == null) return null;
    setGroup(group);
    return group;
  }

  /// Keluar dari grup: kembali ke keadaan kosong.
  void leaveGroup() {
    emit(const MyGroupState(status: MyGroupStatus.empty));
  }

  MyGroupState _seedState(GroupScenario scenario) {
    switch (scenario) {
      case GroupScenario.member:
        return MyGroupState(
          status: MyGroupStatus.loaded,
          group: GroupDummyData.estafetGroup,
        );
      case GroupScenario.newHost:
        return MyGroupState(
          status: MyGroupStatus.loaded,
          group: GroupDummyData.newlyCreatedGroup,
        );
      case GroupScenario.memberWaiting:
        return MyGroupState(
          status: MyGroupStatus.loaded,
          group: GroupDummyData.pendingMemberGroup,
        );
      case GroupScenario.empty:
        return const MyGroupState(status: MyGroupStatus.empty);
    }
  }
}
