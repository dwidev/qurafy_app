import '../../domain/entities/khatam_bersama_today.dart';
import '../../domain/entities/khatam_group.dart';
import '../../domain/entities/khatam_group_member.dart';
import '../../domain/entities/khatam_relay_slot.dart';

/// Varian papan giliran Estafet untuk **pengembangan**.
///
/// Satu grup contoh hanya punya satu papan contoh, padahal layar Detail
/// memperlakukan empat keadaan giliran secara berbeda. Varian ini memaksa tiap
/// keadaan supaya bisa dilihat langsung tanpa mengubah kode — dipilih lewat
/// sheet "Simulasi state". Di produksi selalu [normal].
enum GroupTurnScenario {
  /// Papan contoh apa adanya (giliranku sedang berjalan).
  normal,

  /// Aku punya giliran, tapi sudah selesai hari ini.
  myTurnDone,

  /// Aku punya giliran yang masih terjadwal (belum jamnya).
  myTurnScheduled,

  /// Tidak ada giliranku; porsi hari ini sedang dipegang orang lain.
  otherRunning,

  /// Tidak ada giliran hari ini untuk siapa pun.
  noneToday,
}

/// Keadaan layar Detail yang dipaksa untuk **pengembangan**.
///
/// Seluruh kelompok "Kondisi app" pada tombol debug demo: keadaan yang tak
/// muncul dari data contoh biasa (galat, target lewat, khatam berhasil, arsip,
/// ruang tunggu). Di produksi selalu [normal].
enum GroupDetailScenario {
  /// Detail grup apa adanya menurut id.
  normal,

  /// Grup Estafet yang targetnya sudah terlewat → fakta "lewat target".
  targetPassed,

  /// Grup Estafet yang seluruh porsinya tuntas → kartu "Khatam berhasil".
  estafetComplete,

  /// Pemuatannya gagal → pesan galat + tombol "Coba lagi".
  error,
}

/// Data contoh untuk fitur Khatam Bareng saat UI belum tersambung ke API.
///
/// Semuanya hardcode dan murni untuk melihat tampilan tiap keadaan: satu grup
/// Estafet lengkap, satu grup Bersama, dan satu grup arsip. Saat lapisan data
/// nyata masuk, berkas ini cukup dihapus — tidak ada bagian lain yang bergantung
/// padanya selain Cubit lokal.
class GroupDummyData {
  GroupDummyData._();

  /// Varian papan giliran yang sedang aktif (hanya untuk pengembangan).
  ///
  /// Sengaja statis global supaya `GroupDetailCubit` tidak perlu mengubah
  /// tanda tangannya demi kebutuhan demo. Di produksi nilainya tetap [normal].
  static GroupTurnScenario turnScenario = GroupTurnScenario.normal;

  /// Keadaan layar Detail yang dipaksa (hanya untuk pengembangan).
  ///
  /// Satu tombol debug di tab "Bareng" menyetel nilai ini lalu memuat ulang,
  /// supaya tiap keadaan UI yang sulit dipicu (galat, target lewat, 100%
  /// tuntas, arsip) bisa dilihat langsung. Di produksi nilainya tetap
  /// [GroupDetailScenario.normal].
  static GroupDetailScenario detailScenario = GroupDetailScenario.normal;

  /// Kode undangan tetap untuk tiap grup contoh. Format `GRP-XXXX-XXXX`.
  ///
  /// Sengaja konstanta, bukan acak, supaya mudah dites dan ditampilkan ulang.
  static const Map<String, String> _codes = {
    'grp-estafet-1': 'GRP-8FA2-31KD',
    'grp-bersama-1': 'GRP-JUZ3-0BRS',
  };

  /// Kode undangan sebuah grup. Untuk grup yang tidak punya kode tetap
  /// (mis. grup baru), kode diturunkan dari [KhatamGroup.id] agar stabil.
  static String codeFor(KhatamGroup group) {
    final fixed = _codes[group.id];
    if (fixed != null) return fixed;
    var hash = 0;
    for (final unit in group.id.codeUnits) {
      hash = (hash * 31 + unit) & 0x7FFFFFFF;
    }
    const alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final buf = StringBuffer('GRP-');
    for (var i = 0; i < 4; i++) {
      buf.write(alphabet[(hash >> (i * 5)) & 0x1F]);
    }
    buf.write('-');
    for (var i = 4; i < 8; i++) {
      buf.write(alphabet[(hash >> (i * 5)) & 0x1F]);
    }
    return buf.toString();
  }

  /// Grup contoh yang cocok dengan kode undangan, atau `null`.
  static KhatamGroup? groupForCode(String code) {
    final normalized = code.trim().toUpperCase().replaceAll(' ', '');
    if (normalized.isEmpty) return null;
    for (final group in [estafetGroup, bersamaGroup]) {
      if (codeFor(group) == normalized) return group;
    }
    return null;
  }

  /// Grup Estafet lengkap — punya giliran berjalan, anggota campur (sebagian
  /// tanpa consent), dan porsi terbuka untuk relay.
  static KhatamGroup get estafetGroup => KhatamGroup(
    id: 'grp-estafet-1',
    name: 'Khatam Keluarga',
    mode: KhatamGroupMode.estafet,
    targetDate: DateTime.now().add(const Duration(days: 23)),
    memberCount: 5,
    collectiveProgressPercent: 42,
    isHost: true,
    previewMembers: membersFor(KhatamGroupMode.estafet),
  );

  /// Grup yang **baru saja dibuat** oleh host — masih di ruang tunggu
  /// (`isStarted: false`). Dipakai skenario "host baru buat grup": yang tampil
  /// QR undangan, kode unik, dan daftar anggota yang sudah bergabung.
  static KhatamGroup get newlyCreatedGroup => KhatamGroup(
    id: 'grp-new-host',
    name: 'Khatam Keluarga Baru',
    mode: KhatamGroupMode.estafet,
    targetDate: DateTime.now().add(const Duration(days: 30)),
    memberCount: 1,
    collectiveProgressPercent: 0,
    isHost: true,
    isStarted: false,
    previewMembers: lobbyMembers,
  );

  /// Anggota yang sudah bergabung di ruang tunggu — host lebih dulu, lalu dua
  /// yang menyusul lewat kode/QR. Dipakai layar lobby.
  static const List<KhatamGroupMember> lobbyMembers = [
    KhatamGroupMember(
      id: 'lobby-host',
      name: 'Kamu',
      isHost: true,
      isMe: true,
      hasConsent: true,
      progressPercent: 0,
    ),
    KhatamGroupMember(
      id: 'lobby-2',
      name: 'Aisyah',
      isHost: false,
      hasConsent: true,
      progressPercent: 0,
    ),
    KhatamGroupMember(
      id: 'lobby-3',
      name: 'Fajar',
      isHost: false,
      hasConsent: true,
      progressPercent: 0,
    ),
  ];

  /// Grup ruang tunggu yang pengguna **ikuti sebagai anggota** (`isHost: false`)
  /// dan belum dimulai. Dipakai skenario "anggota menunggu host".
  static KhatamGroup get pendingMemberGroup => KhatamGroup(
    id: 'grp-member-waiting',
    name: 'Khatam Bareng Kantor',
    mode: KhatamGroupMode.bersama,
    targetDate: DateTime.now().add(const Duration(days: 21)),
    memberCount: 4,
    collectiveProgressPercent: 0,
    targetRange: 'Juz 29 · Al-Mulk 1 → Al-Mursalat 50',
    isHost: false,
    isStarted: false,
    previewMembers: pendingMemberRoster,
  );

  /// Anggota di ruang tunggu versi anggota — host di depan, lalu "Kamu" dan
  /// dua yang lain. Dipakai layar lobby sisi anggota.
  static const List<KhatamGroupMember> pendingMemberRoster = [
    KhatamGroupMember(
      id: 'pw-host',
      name: 'Umar',
      isHost: true,
      hasConsent: true,
      progressPercent: 0,
    ),
    KhatamGroupMember(
      id: 'pw-2',
      name: 'Kamu',
      isHost: false,
      isMe: true,
      hasConsent: true,
      progressPercent: 0,
    ),
    KhatamGroupMember(
      id: 'pw-3',
      name: 'Sarah',
      isHost: false,
      hasConsent: true,
      progressPercent: 0,
    ),
    KhatamGroupMember(
      id: 'pw-4',
      name: 'Dimas',
      isHost: false,
      hasConsent: true,
      progressPercent: 0,
    ),
  ];

  /// Direktori pengguna yang bisa dicari saat mengundang anggota manual di
  /// layar Buat Grup. Tanpa API, ini daftar hardcode; kelak diganti pencarian
  /// server. Semua `hasConsent: false` dan tanpa progres — consent diatur
  /// anggota sendiri di pengaturan grup (`docs` §10), bukan saat diundang.
  static const List<KhatamGroupMember> searchableUsers = [
    KhatamGroupMember(
      id: 'u-aisyah',
      name: 'Aisyah Putri',
      isHost: false,
      hasConsent: false,
    ),
    KhatamGroupMember(
      id: 'u-fajar',
      name: 'Fajar Nugroho',
      isHost: false,
      hasConsent: false,
    ),
    KhatamGroupMember(
      id: 'u-nadia',
      name: 'Nadia Salsabila',
      isHost: false,
      hasConsent: false,
    ),
    KhatamGroupMember(
      id: 'u-rizki',
      name: 'Rizki Pratama',
      isHost: false,
      hasConsent: false,
    ),
    KhatamGroupMember(
      id: 'u-hana',
      name: 'Hana Maulida',
      isHost: false,
      hasConsent: false,
    ),
    KhatamGroupMember(
      id: 'u-bagas',
      name: 'Bagas Setiawan',
      isHost: false,
      hasConsent: false,
    ),
    KhatamGroupMember(
      id: 'u-sarah',
      name: 'Sarah Amelia',
      isHost: false,
      hasConsent: false,
    ),
    KhatamGroupMember(
      id: 'u-dimas',
      name: 'Dimas Ardian',
      isHost: false,
      hasConsent: false,
    ),
    KhatamGroupMember(
      id: 'u-umar',
      name: 'Umar Hakim',
      isHost: false,
      hasConsent: false,
    ),
    KhatamGroupMember(
      id: 'u-laila',
      name: 'Laila Rahmawati',
      isHost: false,
      hasConsent: false,
    ),
    KhatamGroupMember(
      id: 'u-ibrahim',
      name: 'Ibrahim Malik',
      isHost: false,
      hasConsent: false,
    ),
    KhatamGroupMember(
      id: 'u-zahra',
      name: 'Zahra Nabila',
      isHost: false,
      hasConsent: false,
    ),
  ];

  /// Cari pengguna berdasarkan nama (case-insensitive, cocok sebagian).
  ///
  /// [excludeIds] membuang yang sudah dipilih agar tidak tampil dobel di
  /// hasil pencarian. Kueri kosong mengembalikan daftar kosong — layar Buat
  /// Grup menampilkan ajakan mengetik, bukan seluruh direktori.
  static List<KhatamGroupMember> searchUsers(
    String query, {
    Set<String> excludeIds = const {},
  }) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return const [];
    return searchableUsers
        .where((u) => !excludeIds.contains(u.id))
        .where((u) => u.name.toLowerCase().contains(q))
        .toList();
  }

  /// Grup Khatam Bersama — target rentang tertentu, progres agregat.
  static KhatamGroup get bersamaGroup => KhatamGroup(
    id: 'grp-bersama-1',
    name: 'Bareng Juz 30',
    mode: KhatamGroupMode.bersama,
    targetDate: DateTime.now().add(const Duration(days: 11)),
    memberCount: 8,
    collectiveProgressPercent: 68,
    targetRange: 'Juz 30 · An-Naba 1 → An-Nas 6',
    isHost: false,
    previewMembers: membersFor(KhatamGroupMode.bersama),
  );

  /// Grup arsip — bagian "Terarsip" di daftar.
  static KhatamGroup get archivedGroup => KhatamGroup(
    id: 'grp-archived-1',
    name: 'Khatam Ramadan 1446',
    mode: KhatamGroupMode.estafet,
    targetDate: DateTime.now().subtract(const Duration(days: 40)),
    memberCount: 12,
    collectiveProgressPercent: 100,
    isArchived: true,
    isHost: false,
    previewMembers: const [
      KhatamGroupMember(
        id: 'a-1',
        name: 'Aisyah',
        isHost: true,
        hasConsent: true,
        progressPercent: 100,
      ),
      KhatamGroupMember(
        id: 'a-2',
        name: 'Fajar',
        isHost: false,
        hasConsent: true,
        progressPercent: 100,
      ),
      KhatamGroupMember(
        id: 'a-3',
        name: 'Nadia',
        isHost: false,
        hasConsent: true,
        progressPercent: 100,
      ),
    ],
  );

  static List<KhatamGroup> get activeGroups => [estafetGroup, bersamaGroup];

  static List<KhatamGroup> get archivedGroups => [archivedGroup];

  static KhatamGroup? findGroup(String id) {
    for (final group in [
      estafetGroup,
      bersamaGroup,
      archivedGroup,
      newlyCreatedGroup,
    ]) {
      if (group.id == id) return group;
    }
    return null;
  }

  /// Anggota grup Estafet: host terbuka, dua anggota tanpa consent.
  static List<KhatamGroupMember> membersFor(KhatamGroupMode mode) {
    if (mode == KhatamGroupMode.estafet) {
      return const [
        KhatamGroupMember(
          id: 'm-1',
          name: 'Kamu',
          isHost: true,
          isMe: true,
          hasConsent: true,
          progressPercent: 46,
        ),
        KhatamGroupMember(
          id: 'm-2',
          name: 'Aisyah',
          isHost: false,
          hasConsent: true,
          progressPercent: 61,
        ),
        KhatamGroupMember(
          id: 'm-3',
          name: 'Fajar',
          isHost: false,
          hasConsent: false,
        ),
        KhatamGroupMember(
          id: 'm-4',
          name: 'Nadia',
          isHost: false,
          hasConsent: true,
          progressPercent: 38,
        ),
        KhatamGroupMember(
          id: 'm-5',
          name: 'Rizki',
          isHost: false,
          hasConsent: false,
        ),
      ];
    }
    return const [
      KhatamGroupMember(
        id: 'b-1',
        name: 'Kamu',
        isHost: false,
        isMe: true,
        hasConsent: true,
        progressPercent: 70,
      ),
      KhatamGroupMember(
        id: 'b-2',
        name: 'Hana',
        isHost: true,
        hasConsent: true,
        progressPercent: 82,
      ),
      KhatamGroupMember(
        id: 'b-3',
        name: 'Bagas',
        isHost: false,
        hasConsent: false,
      ),
      KhatamGroupMember(
        id: 'b-4',
        name: 'Sari',
        isHost: false,
        hasConsent: true,
        progressPercent: 55,
      ),
    ];
  }

  /// Giliran Estafet — urut waktu, campur status & pemegang.
  ///
  /// Angka halaman, juz, dan jumlah ayat adalah **data contoh** yang sejalan
  /// dengan `verseRange`, bukan hasil hitung mushaf nyata (R-38).
  ///
  /// Hasilnya papan dasar yang sudah disesuaikan dengan [turnScenario], supaya
  /// keempat keadaan giliran bisa dilihat lewat pemilih state demo.
  static List<KhatamRelaySlot> get relaySlots =>
      _applyTurnScenario(_baseSlots());

  /// Papan giliran dasar: giliranku (`Kamu`) sedang berjalan di `slot-3`.
  static List<KhatamRelaySlot> _baseSlots() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return [
      KhatamRelaySlot(
        id: 'slot-1',
        dayNumber: 1,
        date: today.subtract(const Duration(days: 1)),
        timeRange: '05:00 – 14:00',
        verseRange: 'Al-Baqarah 1 – 20',
        startSurah: 2,
        startVerse: 1,
        endSurah: 2,
        endVerse: 20,
        startPage: 2,
        endPage: 3,
        startJuz: 1,
        verseCount: 20,
        status: RelayStatus.done,
        holderName: 'Aisyah',
      ),
      KhatamRelaySlot(
        id: 'slot-2',
        dayNumber: 1,
        date: today.subtract(const Duration(days: 1)),
        timeRange: '14:00 – 22:00',
        verseRange: 'Al-Baqarah 21 – 40',
        startSurah: 2,
        startVerse: 21,
        endSurah: 2,
        endVerse: 40,
        startPage: 3,
        endPage: 5,
        startJuz: 1,
        verseCount: 20,
        status: RelayStatus.done,
        isHidden: true,
      ),
      KhatamRelaySlot(
        id: 'slot-3',
        dayNumber: 2,
        date: today,
        timeRange: '05:00 – 14:00',
        verseRange: 'Al-Baqarah 41 – 60',
        startSurah: 2,
        startVerse: 41,
        endSurah: 2,
        endVerse: 60,
        startPage: 5,
        endPage: 7,
        startJuz: 1,
        verseCount: 20,
        status: RelayStatus.running,
        holderName: 'Kamu',
      ),
      KhatamRelaySlot(
        id: 'slot-4',
        dayNumber: 2,
        date: today,
        timeRange: '14:00 – 22:00',
        verseRange: 'Al-Baqarah 61 – 80',
        startSurah: 2,
        startVerse: 61,
        endSurah: 2,
        endVerse: 80,
        startPage: 8,
        endPage: 9,
        startJuz: 1,
        verseCount: 20,
        status: RelayStatus.scheduled,
        isOpenForRelay: true,
      ),
      KhatamRelaySlot(
        id: 'slot-5',
        dayNumber: 3,
        date: today.add(const Duration(days: 1)),
        timeRange: '05:00 – 14:00',
        verseRange: 'Al-Baqarah 81 – 100',
        startSurah: 2,
        startVerse: 81,
        endSurah: 2,
        endVerse: 100,
        startPage: 10,
        endPage: 11,
        startJuz: 1,
        verseCount: 20,
        status: RelayStatus.scheduled,
      ),
      KhatamRelaySlot(
        id: 'slot-6',
        dayNumber: 3,
        date: today.add(const Duration(days: 1)),
        timeRange: '14:00 – 22:00',
        // Bagian lintas surah (Al-Baqarah → Ali Imran) — contoh untuk melihat
        // bagaimana kartu "Bagian terbuka" menangani rentang dua surah.
        verseRange: 'Al-Baqarah 281 – Ali Imran 20',
        startSurah: 2,
        startVerse: 281,
        endSurah: 3,
        endVerse: 20,
        startPage: 48,
        endPage: 50,
        startJuz: 3,
        verseCount: 26,
        status: RelayStatus.scheduled,
        isOpenForRelay: true,
      ),
      KhatamRelaySlot(
        id: 'slot-7',
        dayNumber: 4,
        date: today.add(const Duration(days: 2)),
        timeRange: '05:00 – 14:00',
        verseRange: 'Al-Baqarah 121 – 140',
        startSurah: 2,
        startVerse: 121,
        endSurah: 2,
        endVerse: 140,
        startPage: 14,
        endPage: 15,
        startJuz: 1,
        verseCount: 20,
        status: RelayStatus.scheduled,
      ),
    ];
  }

  /// Menyesuaikan papan dasar menurut [turnScenario] (khusus pengembangan).
  ///
  /// Yang disentuh hanya porsi hari ini milik `Kamu` dan porsi terbuka `slot-4`:
  /// cukup untuk memaksa tiap keadaan tanpa mengarang papan baru.
  static List<KhatamRelaySlot> _applyTurnScenario(List<KhatamRelaySlot> slots) {
    switch (turnScenario) {
      case GroupTurnScenario.normal:
        return slots;
      case GroupTurnScenario.myTurnDone:
        return [
          for (final slot in slots)
            if (slot.id == 'slot-3')
              slot.copyWith(status: RelayStatus.done, isHidden: false)
            else
              slot,
        ];
      case GroupTurnScenario.myTurnScheduled:
        return [
          for (final slot in slots)
            if (slot.id == 'slot-3')
              slot.copyWith(status: RelayStatus.scheduled, isHidden: false)
            else
              slot,
        ];
      case GroupTurnScenario.otherRunning:
        // Porsi hari ini pindah ke Aisyah; aku tak punya giliran hari ini.
        return [
          for (final slot in slots)
            if (slot.id == 'slot-3')
              slot.copyWith(
                status: RelayStatus.running,
                holderName: 'Aisyah',
                isHidden: false,
              )
            else
              slot,
        ];
      case GroupTurnScenario.noneToday:
        // Tak ada yang berjalan hari ini, dan aku tak punya giliran.
        return [
          for (final slot in slots)
            if (slot.id == 'slot-3')
              slot.copyWith(
                status: RelayStatus.scheduled,
                holderName: 'Aisyah',
                isHidden: false,
              )
            else if (slot.id == 'slot-4')
              slot.copyWith(status: RelayStatus.scheduled)
            else
              slot,
        ];
    }
  }

  /// Giliran hari ini milik pengguna (`Kamu`) di grup Estafet, bila ada.
  ///
  /// Porsi milik orang lain tidak pernah dikembalikan.
  static KhatamRelaySlot? get myTurnToday {
    for (final slot in relaySlots) {
      if (!slot.isHidden &&
          slot.holderName == 'Kamu' &&
          slot.status == RelayStatus.running) {
        return slot;
      }
    }
    return null;
  }

  /// Tujuan hari ini untuk mode Bersama. Angka halaman, juz, dan jumlah ayat
  /// adalah contoh (R-38).
  static KhatamBersamaToday get bersamaToday => const KhatamBersamaToday(
    dayNumber: 6,
    verseRange: 'An-Naba 1 – 20',
    startSurah: 78,
    startVerse: 1,
    endSurah: 78,
    endVerse: 20,
    startPage: 582,
    endPage: 583,
    startJuz: 30,
    verseCount: 20,
  );

  static const KhatamBersamaAggregate bersamaAggregate = KhatamBersamaAggregate(
    doneCount: 7,
    totalCount: 8,
  );

  // ───────────────────────────────────────────────────────────────────────
  // Resolver keadaan Detail (demo) — memetakan [detailScenario] ke data.
  // ───────────────────────────────────────────────────────────────────────

  /// Grup contoh setelah menerapkan [detailScenario].
  ///
  /// Seluruh skenario di sini khusus **grup Estafet** — grup Bersama belum
  /// ditangani karena UI-nya akan berbeda. Hanya menyentuh data grup
  /// (persentase, target). Bila skenario tak mengubah grup, [fallback] dipakai
  /// apa adanya.
  static KhatamGroup groupForDetailScenario(KhatamGroup fallback) {
    switch (detailScenario) {
      case GroupDetailScenario.normal:
      case GroupDetailScenario.error:
        return fallback;
      case GroupDetailScenario.targetPassed:
        final now = DateTime.now();
        return estafetGroup.copyWith(
          collectiveProgressPercent: 40,
          targetDate: DateTime(
            now.year,
            now.month,
            now.day,
          ).subtract(const Duration(days: 2)),
        );
      case GroupDetailScenario.estafetComplete:
        return estafetGroup.copyWith(collectiveProgressPercent: 100);
    }
  }

  /// Porsi papan giliran sesuai skenario; `null` = pakai [relaySlots] biasa.
  ///
  /// Skenario "khatam berhasil" menyembunyikan seluruh papan giliran karena
  /// layar sudah digantikan kartu perayaan.
  static List<KhatamRelaySlot>? relaySlotsForDetailScenario() {
    switch (detailScenario) {
      case GroupDetailScenario.estafetComplete:
        return const [];
      default:
        return null;
    }
  }
}
