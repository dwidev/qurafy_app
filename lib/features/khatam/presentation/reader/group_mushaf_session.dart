import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/reader/save_context.dart';
import '../../../khatam_group/presentation/bloc/group_reading_session/group_reading_session_bloc.dart';
import '../../../khatam_group/presentation/reader/group_reader_save_policy.dart';
import 'khatam_mushaf_session.dart';

/// Sesi mushaf untuk **porsi Khatam Bareng** (relay slot).
///
/// Menyimpan lewat `POST /groups/{groupId}/sessions` (§3.20.20) memakai
/// [GroupReaderSavePolicy] yang juga dipakai pembaca grup per-ayat — jadi
/// bentuk wire-nya tidak bercabang antara dua mode tampilan.
///
/// Kontrak menetapkan sesi yang menutup **seluruh** ayat porsi otomatis
/// menandai porsi `done`, dan itu satu-satunya penulis status tersebut. Karena
/// itu menuntaskan porsi di sini memang sama dengan menyimpan sesi: server yang
/// menentukan `slot.status` dari cakupan ayat yang terkirim.
class GroupMushafSession implements KhatamMushafSession {
  final GroupReadingSessionBloc _bloc;
  final GroupReaderSavePolicy _savePolicy;
  final String _groupId;
  final String _slotId;

  /// `true` selama request simpan berjalan; halaman memakai ini untuk menahan
  /// tombol dan menampilkan dialog loading yang sama seperti sesi personal.
  bool _isSaving = false;

  GroupMushafSession({
    required GroupReadingSessionBloc bloc,
    required String groupId,
    required String slotId,
  }) : _bloc = bloc,
       _groupId = groupId,
       _slotId = slotId,
       _savePolicy = GroupReaderSavePolicy(bloc, groupId, slotId);

  /// Dipakai halaman untuk memasang `BlocProvider`/`BlocListener`.
  GroupReadingSessionBloc get bloc => _bloc;

  /// Apakah sedang ada request simpan yang belum selesai.
  bool get isSaving => _isSaving;

  @override
  bool get canSave => _groupId.isNotEmpty && _slotId.isNotEmpty;

  @override
  Future<void> save(SaveContext context) async {
    if (!canSave) return;

    _isSaving = true;
    await _savePolicy.save(context);
  }

  /// Panggil setelah state simpan selesai (sukses/gagal) supaya tombol aktif
  /// kembali dan halaman tidak menahan status lama.
  void clearSaving() => _isSaving = false;

  /// Menuntaskan porsi: kirim sesi ke endpoint grup.
  ///
  /// Tidak ada endpoint completion terpisah untuk relay — kontrak §3.20.20
  /// menyatakan sesi yang menutup seluruh ayat porsi otomatis menandai porsi
  /// `done`. Jadi "selesaikan" = simpan, dan status akhirnya ditentukan server
  /// dari cakupan `start`/`end` yang dikirim. Halaman menutup dirinya sendiri
  /// lewat [popAfterSaved] setelah bloc melapor sukses, supaya tidak ada
  /// halaman yang hilang sebelum sesinya benar-benar tersimpan.
  @override
  Future<void> complete(BuildContext context, SaveContext saveContext) {
    return save(saveContext);
  }

  /// Pop halaman setelah sesi grup tersimpan.
  ///
  /// Dipanggil halaman dari listener saat melihat `GroupReadingSessionSaved`.
  void popAfterSaved(BuildContext context) {
    _isSaving = false;
    if (context.mounted) context.pop();
  }

  @override
  void dispose() => _bloc.close();
}
