import '../../domain/entities/khatam_bersama_today.dart';
import '../../domain/entities/khatam_group.dart';
import '../../domain/entities/khatam_group_analytics.dart';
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

  static KhatamGroup? findGroup(String id) {
    for (final group in [
      estafetGroup,
      bersamaGroup,
      archivedGroup,
      newlyCreatedGroup,
      ...historyGroups,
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

  // ───────────────────────────────────────────────────────────────────────
  // Analitik grup (demo) — seri harian, sebaran porsi, kontribusi anggota.
  // ───────────────────────────────────────────────────────────────────────

  /// Analitik contoh untuk sebuah grup.
  ///
  /// Angka dibangkitkan **deterministik** dari [groupId] supaya tiap grup
  /// (aktif maupun arsip) punya grafik yang berbeda namun tetap sama setiap
  /// kali dibuka — tanpa perlu API. Saat lapisan data nyata hadir, ganti
  /// pemanggilan ini dengan use case analitik grup.
  static KhatamGroupAnalytics analyticsFor(KhatamGroup group) {
    final seed = _seedOf(group.id);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    // Rentang: 21 hari terakhir untuk grup aktif; grup arsip memakai rentang
    // yang berakhir di tanggal target (grup sudah tuntas).
    final rangeEnd = group.isArchived
        ? DateTime(
            group.targetDate.year,
            group.targetDate.month,
            group.targetDate.day,
          )
        : today;
    const span = 21;
    final rangeStart = rangeEnd.subtract(const Duration(days: span - 1));

    // Seri progres: naik dari ~(target akhir - 30) menuju target akhir, dengan
    // riak kecil supaya tidak terasa garis lurus.
    final targetEnd = group.isArchived
        ? 100
        : group.collectiveProgressPercent.clamp(0, 100);
    final startPercent = (targetEnd - 30).clamp(0, 100);
    final progress = <KhatamProgressPoint>[
      for (var i = 0; i < span; i++)
        KhatamProgressPoint(
          date: rangeStart.add(Duration(days: i)),
          percent: _progressAt(
            startPercent: startPercent,
            endPercent: targetEnd,
            index: i,
            span: span,
            seed: seed,
          ),
        ),
    ];

    // Sebaran porsi: diturunkan dari papan contoh agar konsisten dengan Detail.
    final slots = _breakdownFor(group);

    // Roster grup yang punya `previewMembers` sendiri (mis. grup riwayat) dipakai
    // apa adanya; bila tidak, jatuh ke roster contoh sesuai mode.
    final members = group.previewMembers.isNotEmpty
        ? group.previewMembers
        : membersFor(group.mode);

    // Rincian "siapa membaca apa": porsi papan giliran (Estafet) + pelengkap
    // kurasi contoh, supaya tiap anggota ber-consent punya bacaan memadai.
    final boardSlots = group.isArchived
        ? const <KhatamRelaySlot>[]
        : (group.mode == KhatamGroupMode.estafet
              ? relaySlots
              : const <KhatamRelaySlot>[]);
    final memberDetails = _memberDetailsFor(group, members, boardSlots, seed);

    // Kontribusi diturunkan dari rincian bacaan (satu sumber kebenaran), jadi
    // bilah kontribusi selalu cocok dengan daftar bacaan anggota — dan tak
    // pernah nol untuk anggota ber-consent yang punya bacaan.
    final contributions = <KhatamMemberContribution>[
      for (final detail in memberDetails)
        KhatamMemberContribution(
          member: detail.member,
          portionsDone: detail.portionsDone,
          portionsTaken: detail.portionsTaken,
        ),
    ];

    final archivesStreak = group.isArchived ? 21 : 6 + seed % 8;
    final longest = group.isArchived ? 21 : archivesStreak + 4 + seed % 5;

    final daysElapsed = span;
    final portionsDone = slots.done;
    final avg = daysElapsed == 0
        ? 0.0
        : double.parse((portionsDone / daysElapsed).toStringAsFixed(1));

    return KhatamGroupAnalytics(
      progress: progress,
      slots: slots,
      contributions: contributions,
      memberDetails: memberDetails,
      currentStreak: archivesStreak,
      longestStreak: longest,
      averagePortionsPerDay: avg,
      rangeStart: rangeStart,
      rangeEnd: rangeEnd,
    );
  }

  /// Ringkasan riwayat satu grup (untuk kartu di daftar riwayat).
  ///
  /// Status diturunkan dari keadaan grup: grup aktif → `active`; grup arsip
  /// dengan progres 100% → `completed`; grup arsip dengan progres kurang dari
  /// itu → `left` (pengguna berhenti di tengah jalan).
  static GroupArchiveSummary historySummaryFor(KhatamGroup group) {
    final analytics = analyticsFor(group);
    return GroupArchiveSummary(
      group: group,
      status: _historyStatusOf(group),
      portionsDone: analytics.slots.done,
      portionsTotal: analytics.slots.total,
      memberCount: group.memberCount,
    );
  }

  static GroupHistoryStatus _historyStatusOf(KhatamGroup group) {
    if (!group.isArchived) return GroupHistoryStatus.active;
    if (group.collectiveProgressPercent >= 100) {
      return GroupHistoryStatus.completed;
    }
    // Grup arsip yang pengguna tinggalkan di tengah jalan (contoh riwayat
    // menandainya lewat id `grp-hist-left`).
    if (group.id.contains('left')) return GroupHistoryStatus.left;
    return GroupHistoryStatus.archived;
  }

  /// Grup lampau untuk demo **riwayat**: satu tuntas, satu keluar di tengah,
  /// satu diarsipkan. Semuanya `isArchived: true` (bukan grup aktif pengguna).
  static final List<KhatamGroup> historyGroups = [
    // Tuntas — progres 100%.
    KhatamGroup(
      id: 'grp-hist-done',
      name: 'Khatam Ramadan 1446',
      mode: KhatamGroupMode.estafet,
      targetDate: DateTime.now().subtract(const Duration(days: 96)),
      memberCount: 12,
      collectiveProgressPercent: 100,
      isArchived: true,
      previewMembers: const [
        KhatamGroupMember(
          id: 'hd-1',
          name: 'Aisyah',
          isHost: true,
          hasConsent: true,
          progressPercent: 100,
        ),
        KhatamGroupMember(
          id: 'hd-2',
          name: 'Fajar',
          isHost: false,
          hasConsent: true,
          progressPercent: 100,
        ),
        KhatamGroupMember(
          id: 'hd-3',
          name: 'Nadia',
          isHost: false,
          hasConsent: true,
          progressPercent: 100,
        ),
      ],
    ),
    // Keluar di tengah — progres 54%, arsip.
    KhatamGroup(
      id: 'grp-hist-left',
      name: 'Khatam Bareng Kantor',
      mode: KhatamGroupMode.estafet,
      targetDate: DateTime.now().subtract(const Duration(days: 41)),
      memberCount: 8,
      collectiveProgressPercent: 54,
      isArchived: true,
      previewMembers: const [
        KhatamGroupMember(
          id: 'hl-1',
          name: 'Umar',
          isHost: true,
          hasConsent: true,
          progressPercent: 54,
        ),
        KhatamGroupMember(
          id: 'hl-2',
          name: 'Sarah',
          isHost: false,
          hasConsent: false,
        ),
      ],
    ),
    // Diarsipkan (mode Bersama) — progres 88%.
    KhatamGroup(
      id: 'grp-hist-archived',
      name: 'Bareng Juz 30',
      mode: KhatamGroupMode.bersama,
      targetDate: DateTime.now().subtract(const Duration(days: 130)),
      memberCount: 6,
      collectiveProgressPercent: 88,
      targetRange: 'Juz 30 · An-Naba 1 → An-Nas 6',
      isArchived: true,
      previewMembers: const [
        KhatamGroupMember(
          id: 'ha-1',
          name: 'Hana',
          isHost: true,
          hasConsent: true,
          progressPercent: 88,
        ),
      ],
    ),
    // Keluarga — tuntas, selesai lebih lama.
    KhatamGroup(
      id: 'grp-hist-family',
      name: 'Khatam Keluarga 1445',
      mode: KhatamGroupMode.estafet,
      targetDate: DateTime.now().subtract(const Duration(days: 300)),
      memberCount: 5,
      collectiveProgressPercent: 100,
      isArchived: true,
      previewMembers: const [
        KhatamGroupMember(
          id: 'hf-1',
          name: 'Ayah',
          isHost: true,
          hasConsent: true,
          progressPercent: 100,
        ),
        KhatamGroupMember(
          id: 'hf-2',
          name: 'Ibu',
          isHost: false,
          hasConsent: true,
          progressPercent: 100,
        ),
      ],
    ),
  ];

  /// Mencari grup riwayat menurut id, atau `null`.
  static KhatamGroup? findHistoryGroup(String id) {
    for (final group in historyGroups) {
      if (group.id == id) return group;
    }
    return null;
  }

  /// Seed deterministik dari id grup (stabil lintas pemanggilan).
  static int _seedOf(String id) {
    var hash = 0;
    for (final unit in id.codeUnits) {
      hash = (hash * 31 + unit) & 0x7FFFFFFF;
    }
    return hash;
  }

  /// Progres pada langkah [index] dari garis [startPercent]→[endPercent],
  /// dengan riak deterministik ±3 agar grafik tidak rata sempurna.
  static int _progressAt({
    required int startPercent,
    required int endPercent,
    required int index,
    required int span,
    required int seed,
  }) {
    if (span <= 1) return endPercent;
    final t = index / (span - 1);
    final base = startPercent + ((endPercent - startPercent) * t);
    // Riak: dua gelombang berfase beda, amplitudo kecil, tak melewati 0–100.
    final ripple = (seed % 5 - 2) * 0.6 * (1 - t) * 2;
    final value = (base + ripple).round();
    return value.clamp(0, 100);
  }

  /// Sebaran status porsi untuk sebuah grup.
  ///
  /// Grup aktif (Estafet) memakai papan contoh yang sama dengan layar Detail,
  /// jadi angka analitik konsisten dengan apa yang dilihat pengguna. Grup arsip
  /// dianggap seluruh porsinya tuntas.
  static KhatamSlotBreakdown _breakdownFor(KhatamGroup group) {
    if (group.isArchived) {
      return const KhatamSlotBreakdown(
        done: 12,
        running: 0,
        scheduled: 0,
        missed: 0,
        open: 0,
      );
    }
    final slots = group.mode == KhatamGroupMode.estafet ? relaySlots : const <KhatamRelaySlot>[];
    var done = 0;
    var running = 0;
    var scheduled = 0;
    var missed = 0;
    var open = 0;
    for (final slot in slots) {
      switch (slot.status) {
        case RelayStatus.done:
          done++;
        case RelayStatus.running:
          running++;
        case RelayStatus.scheduled:
          scheduled++;
        case RelayStatus.missed:
          missed++;
      }
      if (slot.isOpenForRelay) open++;
    }
    return KhatamSlotBreakdown(
      done: done,
      running: running,
      scheduled: scheduled,
      missed: missed,
      open: open,
    );
  }

  /// Rincian per anggota: kontribusi + daftar bacaan (surah/ayat) yang dipegang.
  ///
  /// Data contoh sengaja dibuat **lengkap** — bukan nol — supaya analitik terlihat
  /// seperti grup sungguhan yang sedang berjalan: tiap anggota ber-consent
  /// memegang **beberapa** porsi bacaan yang tersebar di banyak surah & hari.
  ///
  /// Untuk grup Estafet, porsi nyata dari papan giliran (bila ada pemegang
  /// terbuka) tetap dipakai lebih dulu; sisa porsi dilengkapi dari kurasi contoh
  /// deterministik. Slot yang tersembunyi **tidak pernah** bocor ke siapa pun.
  /// Untuk mode Bersama, seluruh bacaan diambil dari kurasi contoh.
  ///
  /// Anggota tanpa consent → [KhatamMemberDetail.readings] kosong & angka nol.
  static List<KhatamMemberDetail> _memberDetailsFor(
    KhatamGroup group,
    List<KhatamGroupMember> members,
    List<KhatamRelaySlot> slots,
    int seed,
  ) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    // Porsi nyata dari papan (pemegang terbuka saja) — hanya untuk Estafet.
    final boardByHolder = <String, List<KhatamReadingDetail>>{};
    if (group.mode == KhatamGroupMode.estafet) {
      for (final slot in slots) {
        if (slot.isHidden) continue; // jangan pernah bocorkan pemegang tersembunyi
        final name = slot.holderName;
        if (name == null || name.isEmpty) continue;
        boardByHolder.putIfAbsent(name, () => []).add(_readingFromSlot(slot));
      }
    }

    // Bangun detail tiap anggota: porsi papan + pelengkap kurasi contoh, agar
    // tidak ada kartu anggota ber-consent yang kosong.
    return [
      for (var i = 0; i < members.length; i++)
        _detailFor(
          member: members[i],
          index: i,
          boardReadings: boardByHolder[members[i].name] ?? const [],
          today: today,
          seed: seed,
        ),
    ];
  }

  static KhatamReadingDetail _readingFromSlot(KhatamRelaySlot slot) {
    return KhatamReadingDetail(
      id: slot.id,
      verseRange: slot.verseRange,
      startSurah: slot.startSurah,
      startVerse: slot.startVerse,
      endSurah: slot.endSurah,
      endVerse: slot.endVerse,
      verseCount: slot.verseCount,
      juz: slot.startJuz,
      page: slot.startPage,
      status: _readingStatusOf(slot.status),
      date: slot.date,
      timeRange: slot.timeRange,
    );
  }

  static KhatamReadingStatus _readingStatusOf(RelayStatus status) {
    switch (status) {
      case RelayStatus.done:
        return KhatamReadingStatus.done;
      case RelayStatus.running:
        return KhatamReadingStatus.running;
      case RelayStatus.scheduled:
        return KhatamReadingStatus.scheduled;
      case RelayStatus.missed:
        return KhatamReadingStatus.missed;
    }
  }

  /// Kurasi porsi contoh: surah, rentang ayat, juz, dan halaman.
  ///
  /// Angka adalah **data contoh** yang sejalan dengan nama surah (bukan hasil
  /// hitung mushaf nyata, R-38). Rentangnya sengaja bervariasi — termasuk satu
  /// bagian lintas surah — supaya daftar bacaan terasa hidup.
  static const List<
    ({
      int startSurah,
      int startVerse,
      int endSurah,
      int endVerse,
      int juz,
      int page,
      String range,
    })
  >
  _curatedPortions = [
    (
      startSurah: 2,
      startVerse: 1,
      endSurah: 2,
      endVerse: 20,
      juz: 1,
      page: 2,
      range: 'Al-Baqarah 1 – 20',
    ),
    (
      startSurah: 2,
      startVerse: 161,
      endSurah: 2,
      endVerse: 180,
      juz: 2,
      page: 24,
      range: 'Al-Baqarah 161 – 180',
    ),
    (
      startSurah: 2,
      startVerse: 41,
      endSurah: 2,
      endVerse: 60,
      juz: 1,
      page: 5,
      range: 'Al-Baqarah 41 – 60',
    ),
    (
      startSurah: 2,
      startVerse: 61,
      endSurah: 2,
      endVerse: 80,
      juz: 1,
      page: 8,
      range: 'Al-Baqarah 61 – 80',
    ),
    (
      startSurah: 2,
      startVerse: 81,
      endSurah: 2,
      endVerse: 100,
      juz: 1,
      page: 10,
      range: 'Al-Baqarah 81 – 100',
    ),
    (
      startSurah: 2,
      startVerse: 101,
      endSurah: 2,
      endVerse: 120,
      juz: 1,
      page: 12,
      range: 'Al-Baqarah 101 – 120',
    ),
    (
      startSurah: 2,
      startVerse: 121,
      endSurah: 2,
      endVerse: 140,
      juz: 1,
      page: 14,
      range: 'Al-Baqarah 121 – 140',
    ),
    (
      startSurah: 2,
      startVerse: 141,
      endSurah: 2,
      endVerse: 160,
      juz: 2,
      page: 16,
      range: 'Al-Baqarah 141 – 160',
    ),
    (
      startSurah: 2,
      startVerse: 281,
      endSurah: 3,
      endVerse: 20,
      juz: 3,
      page: 48,
      range: 'Al-Baqarah 281 – Ali \'Imran 20',
    ),
    (
      startSurah: 36,
      startVerse: 1,
      endSurah: 36,
      endVerse: 40,
      juz: 22,
      page: 440,
      range: 'Yasin 1 – 40',
    ),
    (
      startSurah: 55,
      startVerse: 1,
      endSurah: 55,
      endVerse: 40,
      juz: 27,
      page: 531,
      range: 'Ar-Rahman 1 – 40',
    ),
    (
      startSurah: 78,
      startVerse: 1,
      endSurah: 78,
      endVerse: 20,
      juz: 30,
      page: 582,
      range: 'An-Naba 1 – 20',
    ),
  ];

  /// Bangun [KhatamMemberDetail] satu anggota: porsi papan dulu, lalu dilengkapi
  /// porsi kurasi contoh supaya tiap anggota ber-consent punya bacaan memadai.
  ///
  /// Status porsi pelengkap diturunkan dari progres anggota: makin tinggi
  /// progresnya, makin banyak porsi yang berstatus "Selesai".
  static KhatamMemberDetail _detailFor({
    required KhatamGroupMember member,
    required int index,
    required List<KhatamReadingDetail> boardReadings,
    required DateTime today,
    required int seed,
  }) {
    if (!member.hasConsent) {
      return KhatamMemberDetail(
        member: member,
        readings: const [],
        portionsDone: 0,
        portionsTaken: 0,
        versesRead: 0,
      );
    }

    final progress = member.progressPercent ?? 0;
    // Target jumlah bacaan: 3–5 porsi, lebih banyak untuk progres tinggi.
    final target = 3 + ((seed + index) % 3); // 3, 4, atau 5
    final extraCount = (target - boardReadings.length).clamp(0, target);

    final readings = <KhatamReadingDetail>[...boardReadings];
    for (var k = 0; k < extraCount; k++) {
      final porsi = _curatedPortions[(index * 3 + k + seed) % _curatedPortions.length];
      // Satu porsi berjalan, sisanya mengikuti progres, agar ada variasi status.
      final isRunning = k == 0 && progress < 100;
      final status = isRunning
          ? KhatamReadingStatus.running
          : (progress >= 50 ? KhatamReadingStatus.done : KhatamReadingStatus.scheduled);
      final offset = -(k + 1);
      readings.add(
        KhatamReadingDetail(
          id: 'mr-$index-$k',
          verseRange: porsi.range,
          startSurah: porsi.startSurah,
          startVerse: porsi.startVerse,
          endSurah: porsi.endSurah,
          endVerse: porsi.endVerse,
          verseCount: porsi.endVerse - porsi.startVerse + 1,
          juz: porsi.juz,
          page: porsi.page,
          status: status,
          date: today.add(Duration(days: offset)),
          timeRange: k.isEven ? '05:00 – 14:00' : '14:00 – 22:00',
        ),
      );
    }

    final done = readings.where((r) => r.isDone).length;
    final versesRead = readings
        .where((r) => r.isDone)
        .fold<int>(0, (sum, r) => sum + (r.verseCount ?? 0));

    return KhatamMemberDetail(
      member: member,
      readings: readings,
      portionsDone: done,
      portionsTaken: readings.length,
      versesRead: versesRead,
    );
  }
}

/// Bagaimana sebuah grup dalam riwayat berakhir.
enum GroupHistoryStatus {
  /// Masih aktif — pengguna masih mengikutinya.
  active('Aktif'),

  /// Khatam tuntas.
  completed('Tuntas'),

  /// Pengguna keluar sebelum tuntas.
  left('Keluar'),

  /// Arsip (lama tak aktif), sudah tidak diikuti.
  archived('Diarsipkan');

  const GroupHistoryStatus(this.label);

  final String label;
}

/// Ringkasan riwayat satu grup — ditampilkan pada kartu di daftar riwayat.
///
/// "Riwayat" = grup lampau yang pernah diikuti pengguna. Hanya fakta yang bisa
/// dihitung jujur: jumlah anggota, progres akhir, jumlah porsi tuntas. Tak ada
/// "peringkat terbaik" atau urutan siapa paling rajin.
class GroupArchiveSummary {
  final KhatamGroup group;

  /// Bagaimana grup ini berakhir (dipakai untuk label status di kartu).
  final GroupHistoryStatus status;

  /// Porsi yang sudah tuntas saat grup berakhir.
  final int portionsDone;

  /// Total porsi grup.
  final int portionsTotal;

  /// Jumlah anggota yang pernah ikut.
  final int memberCount;

  const GroupArchiveSummary({
    required this.group,
    required this.status,
    required this.portionsDone,
    required this.portionsTotal,
    required this.memberCount,
  });

  /// Grup ini tuntas penuh (semua porsi selesai)?
  bool get isComplete => portionsTotal > 0 && portionsDone >= portionsTotal;
}
