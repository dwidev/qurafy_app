export 'group_detail_event.dart';
export 'group_detail_state.dart';

import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';

import '../../../../../core/network/error/failures.dart';
import '../../../domain/entities/calendar_day.dart';
import '../../../domain/entities/group_changed_event.dart';
import '../../../domain/entities/group_session_created_result.dart';
import '../../../domain/entities/khatam_group.dart';
import '../../../domain/entities/khatam_group_member.dart';
import '../../../domain/entities/khatam_relay_slot.dart';
import '../../../domain/entities/pending_group_member.dart';
import '../../../domain/repositories/khatam_group_repository.dart';
import '../../../domain/services/relay_slot_take_notifier.dart';
import '../../../domain/usecases/delete_group_use_case.dart';
import '../../../domain/usecases/get_group_detail_use_case.dart';
import '../../../domain/usecases/get_group_relay_slots_use_case.dart';
import '../../../domain/usecases/regenerate_group_relay_slots_use_case.dart';
import '../../../domain/usecases/restore_group_use_case.dart';
import '../../../domain/usecases/set_group_consent_use_case.dart';
import '../../../domain/usecases/start_group_use_case.dart';
import '../../../domain/usecases/take_relay_slot_use_case.dart';
import '../../../domain/usecases/update_group_use_case.dart';
import '../../../domain/usecases/watch_group_changed_use_case.dart';
import '../../../domain/usecases/watch_group_session_created_use_case.dart';
import 'group_detail_event.dart';
import 'group_detail_state.dart';
import '../../l10n/khatam_group_labels.dart';

/// BLoC Detail grup (Estafet) — dipakai Detail, lobby, pengaturan, privasi.
///
/// **Tidak menyentuh undangan.** Status/kode undangan adalah urusan
/// [ManageInviteBloc] (layar "Undang anggota" & ruang tunggu); memuatnya di sini
/// hanya menambah satu panggilan jaringan di jalur Detail yang seharusnya
/// ringan. Detail cukup menampilkan grup, anggota, dan papan giliran.
@injectable
class GroupDetailBloc extends Bloc<GroupDetailEvent, GroupDetailState> {
  /// Ukuran halaman bilah "Bagian terbuka" (§3.20.4). Kontrak §3.20.3 menyebut
  /// pemuatan page 1 memakai `limit=20`; halaman lanjutan mengikuti angka sama.
  static const int _openSlotsPageSize = 20;

  final String groupId;
  final GetGroupDetailUseCase _getGroupDetail;
  final GetGroupRelaySlotsUseCase _getRelaySlots;
  final StartGroupUseCase _startGroup;
  final TakeRelaySlotUseCase _takeRelaySlot;
  final RegenerateGroupRelaySlotsUseCase _regenerateRelaySlots;
  final UpdateGroupUseCase _updateGroup;
  final SetGroupConsentUseCase _setGroupConsent;
  final RestoreGroupUseCase _restoreGroup;
  final DeleteGroupUseCase _deleteGroup;
  final RelaySlotTakeNotifier _takeNotifier;
  final WatchGroupSessionCreatedUseCase _watchGroupSessionCreated;
  final WatchGroupChangedUseCase _watchGroupChanged;

  /// Langganan kabar "porsi diambil di layar lain" (mis. Papan giliran) agar
  /// porsi itu dibuang dari state **tanpa** memanggil ulang API.
  StreamSubscription<RelaySlotTakenEvent>? _takeSubscription;

  /// Langganan kabar "sesi baca giliran baru" dari server.
  StreamSubscription<GroupSessionCreatedResult>? _sessionCreatedSubscription;

  /// Langganan kabar "grup berubah" (nama / tanggal target) dari layar lain
  /// (mis. Kelola grup). Menjaga Detail tetap sinkron tanpa memuat ulang.
  StreamSubscription<GroupChangedEvent>? _groupChangedSubscription;

  GroupDetailBloc(
    @factoryParam String param1,
    this._getGroupDetail,
    this._getRelaySlots,
    this._startGroup,
    this._takeRelaySlot,
    this._regenerateRelaySlots,
    this._updateGroup,
    this._setGroupConsent,
    this._restoreGroup,
    this._deleteGroup,
    this._takeNotifier,
    this._watchGroupSessionCreated,
    this._watchGroupChanged,
  ) : groupId = param1,
      super(const GroupDetailState()) {
    on<LoadGroupDetail>(_onLoad);
    on<SeedGroupDetail>(_onSeed);
    on<RefreshGroupDetail>(_onRefresh);
    on<StartGroup>(_onStart);
    on<TakeRelaySlotEvent>(_onTakeRelaySlot);
    on<RegenerateRelaySlotsEvent>(_onRegenerateRelaySlots);
    on<LoadMoreOpenRelaySlots>(_onLoadMoreOpenRelaySlots);
    on<_RelaySlotTakenElsewhere>(_onRelaySlotTakenElsewhere);
    on<_GroupSessionCreated>(_onGroupSessionCreated);
    on<_GroupUpdated>(_onGroupUpdated);
    on<RenameGroup>(_onRename);
    on<ChangeTargetDate>(_onChangeTargetDate);
    on<SetConsent>(_onSetConsent);
    on<RestoreGroup>(_onRestore);
    on<DeleteGroup>(_onDelete);
    on<ClearGroupDetailMessage>(_onClearMessage);

    // Dengarkan kabar "porsi diambil" dari layar lain (mis. Papan giliran).
    // Hanya untuk grup ini — porsi dari grup lain tak menyentuh state di sini.
    _takeSubscription = _takeNotifier.stream
        .where((e) => e.groupId == groupId)
        .listen((e) => add(_RelaySlotTakenElsewhere(e.slotId, e.slot)));

    // Dengarkan kabar "sesi baca giliran baru" dari server.
    // Hanya untuk grup ini — sesi dari grup lain tidak menyentuh state di sini.
    _sessionCreatedSubscription = _watchGroupSessionCreated()
        .where((r) => r.session.groupId == groupId)
        .listen((r) => add(_GroupSessionCreated(r)));

    // Dengarkan kabar "grup diperbarui" (nama / tanggal target) dari layar lain
    // (mis. Kelola grup) **dan** perangkat lain. Hanya `updated` untuk grup ini
    // yang menyentuh state — keluar/hapus/dll. bukan urusan layar Detail ini.
    _groupChangedSubscription = _watchGroupChanged()
        .where((e) => e.groupId == groupId && e.kind == GroupChangeKind.updated)
        .listen((e) => add(_GroupUpdated(e.group)));
  }

  @override
  Future<void> close() async {
    await _takeSubscription?.cancel();
    await _sessionCreatedSubscription?.cancel();
    await _groupChangedSubscription?.cancel();
    return super.close();
  }

  Future<void> _onLoad(
    LoadGroupDetail event,
    Emitter<GroupDetailState> emit,
  ) async {
    emit(state.copyWith(isLoading: true, clearError: true));
    await _fetch(emit);
  }

  Future<void> _onRefresh(
    RefreshGroupDetail event,
    Emitter<GroupDetailState> emit,
  ) async {
    await _fetch(emit);
  }

  /// Pakai grup yang sudah dimiliki pemanggil sebagai state awal (lobby).
  /// Tidak ada request: anggota pending/aktif ikut dari `group.members` yang
  /// dikirim server pada respons create/join.
  void _onSeed(SeedGroupDetail event, Emitter<GroupDetailState> emit) {
    emit(
      state.copyWith(
        isLoading: false,
        group: event.group,
        members: event.group.members,
        clearError: true,
      ),
    );
  }

  /// `hasConsent` pemanggil sendiri dari roster ([KhatamGroupMember.isMe]),
  /// atau `null` bila roster tak memuatnya. Dipakai menyelaraskan sakelar
  /// privasi dengan nilai server (§3.20.0, bawaan terlihat).
  static bool? _consentOf(List<KhatamGroupMember> members) {
    for (final m in members) {
      if (m.isMe) return m.hasConsent;
    }
    return null;
  }

  Future<void> _fetch(Emitter<GroupDetailState> emit) async {
    final result = await _getGroupDetail(groupId);
    switch (result) {
      case Left(value: final failure):
        emit(
          state.copyWith(
            isLoading: false,
            error: failure.message,
            errorCode: failure.code,
          ),
        );
      case Right(value: final detail):
        emit(
          state.copyWith(
            isLoading: false,
            group: detail.group,
            members: detail.members,
            relaySlots: detail.relaySlots,
            // `mySlot` (§3.20.3) — giliran pemanggil, dipakai langsung sebagai
            // kartu "Giliranku". Bisa `null` (pemanggil tanpa giliran mendatang)
            // → bersihkan bila begitu, jangan simpan nilai lama.
            mySlot: detail.mySlot,
            clearMySlot: detail.mySlot == null,
            // Daftar "Giliranku" (§3.20.3 `mySlots`, urut menaik) — langsung
            // dari server.
            mySlots: detail.mySlots,
            // Buang kartu tahanan yang kini muncul lagi di `mySlots` server
            // (berarti server menganggapnya belum tuntas lagi) supaya tidak
            // dobel dan tetap ikut status terbaru.
            readMySlots: _pruneRetained(state.readMySlots, detail.mySlots),
            openRelayCount: detail.openRelayCount,
            // Tampil/sembunyi tombol "Susun ulang" datang utuh dari server
            // (§3.20.3 `canRegenerateRelay`) — host + grup berjalan + ada porsi
            // terbuka di hari mendatang. Klien tak menghitung ulang.
            canRegenerateRelay: detail.canRegenerateRelay,
            // Sakelar privasi mengikuti `hasConsent` pemanggil dari server
            // (§3.20.0, bawaan terlihat). Pemanggil dikenali dari `isMe` di
            // roster Detail. Bila roster tak memuat pemanggil, pertahankan
            // nilai sekarang (jangan menebak).
            visibilityOn: _consentOf(detail.members) ?? state.visibilityOn,
            // Bilah "Bagian terbuka" **tidak** memakai cuplikan §3.20.3 —
            // kontrak melarang mencampurnya (urutan berbeda). Kosongkan lalu
            // muat dari §3.20.4 page 1 di bawah.
            openRelaySlots: const [],
            openRelayPage: 0,
            openRelayHasNextPage: true,
            clearError: true,
          ),
        );
        // Muat halaman pertama daftar berpaginasi (§3.20.4) dari nol.
        await _loadOpenSlotsPage(emit, page: 1, initial: true);
    }
  }

  /// Muat satu halaman porsi terbuka dari §3.20.4 `status=open`.
  ///
  /// [initial] menandai pemuatan halaman pertama (isi bilah masih kosong) →
  /// memakai spinner penuh, bukan spinner ujung.
  Future<void> _loadOpenSlotsPage(
    Emitter<GroupDetailState> emit, {
    required int page,
    bool initial = false,
  }) async {
    emit(
      state.copyWith(
        isLoadingOpenSlots: initial,
        isLoadingMoreOpenSlots: !initial,
        clearError: true,
      ),
    );

    final result = await _getRelaySlots(
      GetGroupRelaySlotsParams(
        groupId: groupId,
        page: page,
        limit: _openSlotsPageSize,
        status: 'open',
      ),
    );
    result.fold(
      (failure) => emit(
        state.copyWith(
          isLoadingOpenSlots: false,
          isLoadingMoreOpenSlots: false,
          // Saat halaman pertama gagal, bilah kosong → hentikan paginasi agar
          // geser tak memicu permintaan berulang yang gagal.
          openRelayHasNextPage: false,
          error: failure.message,
          errorCode: failure.code,
        ),
      ),
      (result) => emit(
        state.copyWith(
          isLoadingOpenSlots: false,
          isLoadingMoreOpenSlots: false,
          // Sumber tunggal (§3.20.4). Halaman pertama menggantikan; halaman
          // berikutnya **ditambahkan** — dedup by id karena jendela halaman
          // bisa bergeser antar-permintaan (mis. ada porsi diambil di sela),
          // sehingga satu porsi bisa muncul di dua halaman.
          openRelaySlots: initial
              ? result.slots
              : _appendDeduped(state.openRelaySlots, result.slots),
          openRelayPage: result.page,
          openRelayHasNextPage: result.hasNextPage,
        ),
      ),
    );
  }

  List<KhatamRelaySlot> _appendDeduped(
    List<KhatamRelaySlot> existing,
    List<KhatamRelaySlot> incoming,
  ) {
    final seen = existing.map((s) => s.id).toSet();
    return [...existing, ...incoming.where((s) => seen.add(s.id))];
  }

  /// Geser bilah "Bagian terbuka" sampai ujung → muat halaman berikutnya
  /// (§3.20.4). Halaman pertama sudah dimuat saat Detail dibuka.
  Future<void> _onLoadMoreOpenRelaySlots(
    LoadMoreOpenRelaySlots event,
    Emitter<GroupDetailState> emit,
  ) async {
    if (state.isLoadingOpenSlots ||
        state.isLoadingMoreOpenSlots ||
        !state.openRelayHasNextPage) {
      return;
    }
    await _loadOpenSlotsPage(emit, page: state.openRelayPage + 1);
  }

  /// Porsi [event.slotId] diambil di layar lain (mis. Papan giliran) →
  /// state diperbarui lokal, **tanpa** `GET /groups/{id}` lagi.
  void _onRelaySlotTakenElsewhere(
    _RelaySlotTakenElsewhere event,
    Emitter<GroupDetailState> emit,
  ) {
    final next = _withTakenLocally(
      state,
      slotId: event.slotId,
      slot: event.slot,
    );
    if (next == state) return;
    emit(next);
  }

  /// State dengan porsi hasil `take` (§3.20.6) diterapkan secara lokal.
  ///
  /// Porsi yang diambil bukan lagi terbuka → dibuang dari
  /// [GroupDetailState.openRelaySlots] (badge total ikut turun). Bila [slot]
  /// tersedia (respons `take`), ia ditaruh di tempat yang benar menurut
  /// aturan `mySlots` §3.20.3:
  /// - gilirannya **hari ini atau sebelumnya** → [GroupDetailState.mySlots],
  ///   supaya langsung tampil di daftar "Giliranku" **dan bisa dibaca**;
  /// - gilirannya **mendatang** → [GroupDetailState.relaySlots] (porsi
  ///   pemanggil yang akan datang memang tinggal di potongan itu).
  GroupDetailState _withTakenLocally(
    GroupDetailState state, {
    required String slotId,
    KhatamRelaySlot? slot,
  }) {
    final wasOpen = state.openRelaySlots.any((s) => s.id == slotId);
    if (slot == null) {
      // Tanpa payload hanya bisa membuang dari bilah terbuka; bila memang tak
      // ada di sana, tak ada yang berubah.
      if (!wasOpen) return state;
      return state.copyWith(
        openRelaySlots: state.openRelaySlots
            .where((s) => s.id != slotId)
            .toList(),
        openRelayCount: (state.openRelayCount - 1).clamp(
          0,
          state.openRelayCount,
        ),
      );
    }

    final isDue = !dateOnly(slot.date).isAfter(dateOnly(DateTime.now()));
    // Detail ikut berlangganan notifier-nya sendiri, jadi take dari layar ini
    // memantul balik sebagai event. Bila porsi sudah terserap (dan tak ada lagi
    // di bilah terbuka), jangan terapkan dua kali — badge bisa turun ganda.
    final absorbed = (isDue ? state.mySlots : state.relaySlots).any(
      (s) => s.id == slotId && s == slot,
    );
    if (!wasOpen && absorbed) return state;

    // Porsi hasil `take` pasti terbuka sebelum diambil (§3.20.6), jadi angka
    // total turun walau barisnya belum termuat di bilah; tanpa payload, angka
    // hanya bisa diturunkan bila barisnya memang ada di sana.
    return state.copyWith(
      openRelaySlots: wasOpen
          ? state.openRelaySlots.where((s) => s.id != slotId).toList()
          : state.openRelaySlots,
      openRelayCount: (state.openRelayCount - 1).clamp(0, state.openRelayCount),
      mySlots: isDue ? _upsertSlotById(state.mySlots, slot) : state.mySlots,
      // Porsi mendatang tinggal di potongan `relaySlots` — pertahankan urutan
      // server, jangan urut ulang (hanya ganti di tempat atau tambah di ujung).
      relaySlots: isDue
          ? state.relaySlots.where((s) => s.id != slotId).toList()
          : _replaceOrAppendSlot(state.relaySlots, slot),
    );
  }

  /// [slots] dengan porsi ber-id sama diganti atau ditambahkan di ujung —
  /// urutan lama dipertahankan.
  List<KhatamRelaySlot> _replaceOrAppendSlot(
    List<KhatamRelaySlot> slots,
    KhatamRelaySlot slot,
  ) {
    final index = slots.indexWhere((s) => s.id == slot.id);
    if (index < 0) return [...slots, slot];
    final next = List<KhatamRelaySlot>.from(slots);
    next[index] = slot;
    return next;
  }

  Future<void> _onStart(
    StartGroup event,
    Emitter<GroupDetailState> emit,
  ) async {
    emit(state.copyWith(isActionInProgress: true, clearError: true));
    final result = await _startGroup(
      StartGroupParams(
        groupId: groupId,
        force: event.force,
        startNow: event.startNow,
      ),
    );
    await result.fold(
      (failure) async {
        // Masih ada anggota pending → server mengirim daftar resminya. Pakai itu
        // untuk merapikan roster lokal **tanpa** GET ulang: status ACC tak
        // realtime, jadi roster layar bisa basi (mis. tampak 4 pending, padahal
        // tinggal 2). Daftar dari error inilah yang benar.
        final pending = _pendingMembersOf(failure);
        if (pending != null) {
          emit(
            state.copyWith(
              isActionInProgress: false,
              members: _reconcilePending(state.members, pending),
              error: failure.message,
              errorCode: failure.code,
            ),
          );
          return;
        }
        _emitFailure(emit, failure);
      },
      (group) async {
        emit(state.copyWith(group: group, isActionInProgress: false));
        await _fetch(emit);
      },
    );
  }

  /// Daftar anggota pending dari error `409 GROUP_MEMBERS_PENDING`, atau `null`
  /// bila galat ini bukan soal pending.
  List<PendingGroupMember>? _pendingMembersOf(Failure failure) {
    if (failure is! ServerFailure || failure.code != 'GROUP_MEMBERS_PENDING') {
      return null;
    }
    final data = failure.data;
    final raw = data is Map<String, dynamic> ? data['pendingMembers'] : null;
    return PendingGroupMember.listFromWire(raw);
  }

  /// Merapikan roster lokal memakai daftar pending yang otoritatif dari server:
  /// anggota yang **ada** di [pending] ditandai `pending`, sisanya `active`.
  ///
  /// Urutan masukan dipertahankan. Anggota yang ada di roster tapi tak muncul
  /// di [pending] berarti sudah ACC → dijadikan `active`.
  ///
  /// **Foto ikut disalin.** Daftar ini adalah payload terbaru dari server, jadi
  /// ia juga membawa `image` terkini; tanpa menyalinnya, foto anggota akan
  /// hilang begitu reconcile berjalan (mis. tepat setelah host menekan Start).
  List<KhatamGroupMember> _reconcilePending(
    List<KhatamGroupMember> members,
    List<PendingGroupMember> pending,
  ) {
    final pendingById = {for (final p in pending) p.userId: p};
    return [
      for (final member in members)
        member.copyWith(
          membershipStatus: pendingById.containsKey(member.id)
              ? GroupMemberStatus.pending
              : GroupMemberStatus.active,
          // `image` dari server boleh `null` (belum punya foto) → pakai
          // `clearImage` supaya foto lama tak tertinggal.
          image: () => pendingById[member.id]?.image,
          clearImage: pendingById.containsKey(member.id),
        ),
    ];
  }

  Future<void> _onTakeRelaySlot(
    TakeRelaySlotEvent event,
    Emitter<GroupDetailState> emit,
  ) async {
    final result = await _takeRelaySlot(
      TakeRelaySlotParams(groupId: groupId, slotId: event.slotId),
    );
    await result.fold(
      (failure) async {
        if (_isAlreadyTaken(failure)) {
          // Porsi sudah dipegang orang lain — pemegang barunya tak diketahui,
          // jadi state lokal pasti basi: reload + pesan netral, bukan galat.
          // Kabarkan juga agar layar lain (mis. Papan giliran) membuangnya.
          _takeNotifier.announceTaken(groupId: groupId, slotId: event.slotId);
          await _fetch(emit);
          emit(state.copyWith(message: KhatamGroupMessage.slotTaken));
        } else {
          _emitFailure(emit, failure);
        }
      },
      (taken) {
        // Sukses → state lokal diperbarui dari respons `take` (§3.20.6),
        // **tanpa** GET Detail/list lagi. Porsi yang gilirannya jatuh hari ini
        // langsung masuk "Giliranku" sehingga bisa dibaca seketika.
        _takeNotifier.announceTaken(
          groupId: groupId,
          slotId: event.slotId,
          slot: taken,
        );
        emit(
          _withTakenLocally(
            state,
            slotId: event.slotId,
            slot: taken,
          ).copyWith(message: KhatamGroupMessage.slotTaken),
        );
      },
    );
  }

  /// Bangun ulang papan giliran "besok ke depan" (§3.20.6b).
  ///
  /// Sukses → server mengembalikan [GroupDetail] terbaru, jadi kita bisa
  /// memperbarui `group` + `relaySlots` + `openRelayCount` + `mySlots` sekaligus
  /// **tanpa** `GET /groups/{id}` tambahan, lalu memuat ulang halaman pertama
  /// "Bagian terbuka" dari nol (papan masa depan ikut berubah).
  Future<void> _onRegenerateRelaySlots(
    RegenerateRelaySlotsEvent event,
    Emitter<GroupDetailState> emit,
  ) async {
    emit(state.copyWith(isRegenerating: true, clearError: true));
    final result = await _regenerateRelaySlots(groupId);
    await result.fold((failure) async => _emitFailure(emit, failure), (
      detail,
    ) async {
      emit(
        state.copyWith(
          isRegenerating: false,
          group: detail.group,
          members: detail.members,
          relaySlots: detail.relaySlots,
          mySlot: detail.mySlot,
          clearMySlot: detail.mySlot == null,
          mySlots: detail.mySlots,
          readMySlots: _pruneRetained(state.readMySlots, detail.mySlots),
          openRelayCount: detail.openRelayCount,
          // Respons regenerate juga membawa §3.20.3 lengkap → sinkronkan ulang
          // syarat tombol (porsi terbuka mendatang bisa habis setelah susun).
          canRegenerateRelay: detail.canRegenerateRelay,
          // Papan masa depan berubah → muat ulang bilah terbuka dari nol.
          openRelaySlots: const [],
          openRelayPage: 0,
          openRelayHasNextPage: true,
          clearError: true,
          message: KhatamGroupMessage.boardRegenerated,
        ),
      );
      await _loadOpenSlotsPage(emit, page: 1, initial: true);
    });
  }

  Future<void> _onRename(
    RenameGroup event,
    Emitter<GroupDetailState> emit,
  ) async {
    final name = event.name.trim();
    if (name.isEmpty) return;
    final result = await _updateGroup(
      UpdateGroupParams(groupId: groupId, name: name),
    );
    result.fold((failure) => _emitFailure(emit, failure), (group) {
      emit(state.copyWith(group: group));
    });
  }

  Future<void> _onChangeTargetDate(
    ChangeTargetDate event,
    Emitter<GroupDetailState> emit,
  ) async {
    final result = await _updateGroup(
      UpdateGroupParams(groupId: groupId, targetDate: event.targetDate),
    );
    result.fold((failure) => _emitFailure(emit, failure), (group) {
      emit(state.copyWith(group: group));
    });
  }

  Future<void> _onSetConsent(
    SetConsent event,
    Emitter<GroupDetailState> emit,
  ) async {
    final previous = state.visibilityOn;
    emit(state.copyWith(visibilityOn: event.visibilityOn));
    final result = await _setGroupConsent(
      SetGroupConsentParams(groupId: groupId, visibilityOn: event.visibilityOn),
    );
    result.fold((failure) {
      // Kembalikan sakelar ke keadaan sebelumnya agar UI jujur.
      emit(
        state.copyWith(
          visibilityOn: previous,
          error: failure.message,
          errorCode: failure.code,
        ),
      );
    }, (value) => emit(state.copyWith(visibilityOn: value)));
  }

  Future<void> _onRestore(
    RestoreGroup event,
    Emitter<GroupDetailState> emit,
  ) async {
    final result = await _restoreGroup(groupId);
    result.fold((failure) => _emitFailure(emit, failure), (group) {
      emit(state.copyWith(group: group));
    });
  }

  Future<void> _onDelete(
    DeleteGroup event,
    Emitter<GroupDetailState> emit,
  ) async {
    emit(state.copyWith(isActionInProgress: true, clearError: true));
    final result = await _deleteGroup(groupId);
    result.fold((failure) => _emitFailure(emit, failure), (_) {
      emit(
        state.copyWith(
          isActionInProgress: false,
          deleted: true,
          message: KhatamGroupMessage.groupDeleted,
        ),
      );
    });
  }

  void _onClearMessage(
    ClearGroupDetailMessage event,
    Emitter<GroupDetailState> emit,
  ) {
    if (state.message != null) {
      emit(state.copyWith(clearMessage: true));
    }
  }

  void _emitFailure(Emitter<GroupDetailState> emit, Failure failure) {
    emit(
      state.copyWith(
        isActionInProgress: false,
        error: failure.message,
        errorCode: failure.code,
      ),
    );
  }

  bool _isAlreadyTaken(Failure failure) =>
      failure is ServerFailure && failure.code == 'RELAY_SLOT_ALREADY_TAKEN';

  /// Sesi baca giliran baru tercatat di server → perbarui slot terkait dan
  /// progres kolektif secara lokal tanpa GET ulang.
  void _onGroupSessionCreated(
    _GroupSessionCreated event,
    Emitter<GroupDetailState> emit,
  ) {
    final result = event.result;
    final slot = result.slot;

    final nextMySlot = state.mySlot?.id == slot.id ? slot : null;
    final nextRelaySlots = _replaceSlotById(state.relaySlots, slot);
    final nextOpenRelaySlots = _replaceSlotById(state.openRelaySlots, slot);
    // Daftar "Giliranku" membaca `mySlots` — perbarui juga agar kartu yang
    // baru selesai dibaca langsung berubah jejaknya (mis. "Selesai hari ini").
    final nextMySlots = _replaceSlotById(state.mySlots, slot);
    // Slot yang baru dibaca ditahan di [GroupDetailState.readMySlots] supaya
    // tetap tampil sebagai "Selesai dibaca" walau server mengeluarkannya dari
    // `mySlots` (§3.20.3 mengecualikan porsi `done`) — dek baru hilang saat
    // semua kartu tuntas.
    final nextReadMySlots = _upsertSlotById(state.readMySlots, slot);
    // Tandai jika slot ini baru selesai dibaca → kartunya tetap tampil
    // bertanda "Selesai dibaca" walau server sudah mengeluarkannya dari
    // `mySlots` (hanya saat id ini berubah dari sebelumnya).
    final nextJustCompleted = slot.isDone ? slot.id : state.justCompletedSlotId;
    final nextGroup = state.group?.copyWith(
      collectiveProgressPercent: result.collectiveProgressPercent,
    );

    final myProgress = result.myProgressPercent;
    final nextMembers = (myProgress != null && myProgress > 0)
        ? _withMyProgress(state.members, myProgress)
        : state.members;

    emit(
      state.copyWith(
        group: nextGroup,
        members: nextMembers,
        mySlot: nextMySlot,
        mySlots: nextMySlots,
        readMySlots: nextReadMySlots,
        justCompletedSlotId: nextJustCompleted,
        relaySlots: nextRelaySlots,
        openRelaySlots: nextOpenRelaySlots,
      ),
    );

    // Progres menyentuh 100% → server baru saja memindahkan grup ke completed.
    // Muat ulang Detail supaya `status` ikut terbaca dan overlay penutup muncul
    // (GroupCompletionGate). Tanpa ini, status klien tetap `active`.
    final wasFull = (state.group?.collectiveProgressPercent ?? 0) >= 100;
    if (!wasFull && result.collectiveProgressPercent >= 100) {
      add(const RefreshGroupDetail());
    }
  }

  /// Grup diperbarui di layar lain (mis. Kelola grup menyimpan nama / tanggal
  /// target). Server sudah mengembalikan bentuk terbarunya, jadi cukup ganti
  /// [GroupDetailState.group] — **tanpa** `GET /groups/{id}` ulang.
  ///
  /// Diabaikan bila state belum punya grup (Detail belum termuat atau sudah
  /// dibuang): tak ada yang perlu diselaraskan, dan menghidupkan grup dari nol
  /// di sini bisa menampilkan Detail setengah jadi.
  void _onGroupUpdated(_GroupUpdated event, Emitter<GroupDetailState> emit) {
    final group = event.group;
    if (group == null || state.group == null) return;
    if (state.group == group) return;
    emit(state.copyWith(group: group));
  }

  /// Salinan [members] dengan progres anggota `isMe` diganti [progressPercent].
  ///
  /// Mengembalikan daftar asli (tanpa alokasi) bila tak ada anggota `isMe` atau
  /// angkanya sama — supaya Equatable tidak memicu rebuild kosong.
  List<KhatamGroupMember> _withMyProgress(
    List<KhatamGroupMember> members,
    int progressPercent,
  ) {
    var changed = false;
    final next = [
      for (final member in members)
        if (member.isMe && member.progressPercent != progressPercent)
          () {
            changed = true;
            return member.copyWith(progressPercent: () => progressPercent);
          }()
        else
          member,
    ];
    return changed ? next : members;
  }

  /// Tambah/ganti slot di [slots] berdasarkan id (slot baru ditempatkan di
  /// akhir bila belum ada), lalu urut tanggal menaik. Dipakai untuk menahan
  /// kartu "Giliranku" yang baru selesai dibaca.
  List<KhatamRelaySlot> _upsertSlotById(
    List<KhatamRelaySlot> slots,
    KhatamRelaySlot slot,
  ) {
    final byId = <String, KhatamRelaySlot>{for (final s in slots) s.id: s};
    byId[slot.id] = slot;
    return byId.values.toList()..sort((a, b) => a.date.compareTo(b.date));
  }

  /// Buang dari [retained] setiap slot yang id-nya muncul di [authoritative]
  /// (server kini mengirimnya lagi di `mySlots`). Urutan & objek dipertahankan.
  List<KhatamRelaySlot> _pruneRetained(
    List<KhatamRelaySlot> retained,
    List<KhatamRelaySlot> authoritative,
  ) {
    if (retained.isEmpty) return retained;
    final live = {for (final s in authoritative) s.id};
    final kept = retained.where((s) => !live.contains(s.id)).toList();
    return kept.length == retained.length ? retained : kept;
  }

  /// Ganti slot dengan `id` sama di [slots] dengan [replacement].
  ///
  /// Tidak mengubah urutan; bila tak ada yang cocok, daftar asli dikembalikan
  /// agar Equatable tidak memicu rebuild kosong.
  List<KhatamRelaySlot> _replaceSlotById(
    List<KhatamRelaySlot> slots,
    KhatamRelaySlot replacement,
  ) {
    var changed = false;
    final result = <KhatamRelaySlot>[];
    for (final s in slots) {
      if (s.id == replacement.id) {
        result.add(replacement);
        changed = true;
      } else {
        result.add(s);
      }
    }
    return changed ? result : slots;
  }
}

/// Event internal: porsi diambil di layar lain (bukan oleh Detail sendiri).
///
/// Tidak diekspos ke UI — dipicu dari [RelaySlotTakeNotifier] agar state Detail
/// tetap sinkron tanpa memanggil ulang API.
class _RelaySlotTakenElsewhere extends GroupDetailEvent {
  final String slotId;

  /// Porsi hasil `take` (§3.20.6), bila pengabartinya memilikinya — dipakai
  /// untuk menaruh porsi di `mySlots`/`relaySlots` yang benar tanpa `GET` ulang.
  final KhatamRelaySlot? slot;

  const _RelaySlotTakenElsewhere(this.slotId, this.slot);

  @override
  List<Object?> get props => [slotId, slot];
}

/// Event internal: sesi baca giliran baru saja tercatat di server.
///
/// Tidak diekspos ke UI — dipicu dari [WatchGroupSessionCreatedUseCase] agar
/// slot, papan giliran, dan progres kolektif di state Detail tetap sinkron
/// tanpa memanggil ulang `GET /groups/{id}`.
class _GroupSessionCreated extends GroupDetailEvent {
  final GroupSessionCreatedResult result;

  const _GroupSessionCreated(this.result);

  @override
  List<Object?> get props => [result];
}

/// Event internal: grup diperbarui di layar lain (nama / tanggal target).
///
/// Tidak diekspos ke UI — dipicu dari [WatchGroupChangedUseCase] untuk
/// [GroupChangeKind.updated]. Membawa bentuk grup terbaru dari server supaya
/// Detail dapat menyelaraskan tampilannya tanpa memanggil ulang API.
class _GroupUpdated extends GroupDetailEvent {
  final KhatamGroup? group;

  const _GroupUpdated(this.group);

  @override
  List<Object?> get props => [group];
}
