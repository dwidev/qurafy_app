import 'package:equatable/equatable.dart';

import 'verse_position.dart';

/// Status satu porsi relay di papan giliran.
///
/// `missed` sengaja netral — bukan "gagal", bukan "kamu lalai"
/// (`docs/khatam-group-ui.md` §7). Tidak ada visual alarm/merah untuknya.
///
/// Status persisted hanya empat ini; keadaan "terbuka untuk diambil" dikirim
/// terpisah lewat [KhatamRelaySlot.isOpenForRelay], bukan sebagai status
/// (`docs/api-contract.md` §3.20.0).
enum RelayStatus {
  scheduled('Terjadwal'),
  running('Sedang berjalan'),
  done('Selesai'),
  missed('Terlewat');

  const RelayStatus(this.label);

  final String label;

  /// Memetakan nilai `status` wire (§3.20) ke enum. Nilai tak dikenal jatuh ke
  /// [RelayStatus.scheduled] agar satu nilai baru tak menjatuhkan papan.
  static RelayStatus fromWire(String? value) {
    switch (value) {
      case 'running':
        return RelayStatus.running;
      case 'done':
        return RelayStatus.done;
      case 'missed':
        return RelayStatus.missed;
      case 'scheduled':
      default:
        return RelayStatus.scheduled;
    }
  }

  String get wireValue => name;
}

/// Satu baris pada papan giliran (timeline porsi Estafet).
///
/// Papan **selalu urut waktu** (hari → jam) dan tidak pernah dikelompokkan per
/// anggota (`docs/khatam-group-ui.md` §7).
class KhatamRelaySlot extends Equatable {
  final String id;
  final int dayNumber;
  final DateTime date;

  /// Slot jam, mis. "05:00 – 14:00".
  final String timeRange;

  /// Rentang ayat siap tampil, mis. "Al-Baqarah 21 – 141".
  final String verseRange;

  /// Posisi awal porsi terstruktur. `null` bila data terstruktur tak tersedia —
  /// kartu jatuh ke [verseRange].
  final VersePosition? start;

  /// Posisi akhir porsi terstruktur. `null` mengikuti aturan [start].
  final VersePosition? end;

  /// Jumlah ayat porsi, bila diketahui.
  final int? verseCount;

  final RelayStatus status;

  /// Nama pemegang porsi bila consent-nya ada. `null` + [isHidden] `false`
  /// berarti "Belum dipegang".
  final String? holderName;

  /// **`true` bila porsi ini milik pemanggil** (`docs/api-contract.md`
  /// §3.20.0).
  ///
  /// Ini satu-satunya sumber kebenaran untuk "giliranmu" — **jangan**
  /// menyimpulkannya dari [status]. Sejak §3.20.0 `status` `scheduled`
  /// **termasuk** porsi hari ini yang gilirannya sedang berjalan; `running`
  /// justru berarti porsi sudah diambil/dibaca. Menyimpulkan "giliranmu" dari
  /// `status` membuat porsi `scheduled` hari ini hilang dari layar.
  final bool isMe;

  /// Pemegang ada tetapi tanpa consent → UI menampilkan "Tersembunyi".
  final bool isHidden;

  /// Porsi terbuka untuk diambil siapa pun → tampilkan tombol "Ambil".
  ///
  /// `true` = belum ada pemegang dan boleh diambil. Pemicunya **belum ada
  /// pemegang**, bukan porsi terlewat.
  final bool isOpenForRelay;

  const KhatamRelaySlot({
    required this.id,
    required this.dayNumber,
    required this.date,
    required this.timeRange,
    required this.verseRange,
    this.start,
    this.end,
    this.verseCount,
    required this.status,
    this.holderName,
    this.isMe = false,
    this.isHidden = false,
    this.isOpenForRelay = false,
  });

  /// Teks pemegang porsi sesuai aturan tampilan.
  String get holderLabel {
    if (isHidden) return 'Tersembunyi';
    if (holderName == null || holderName!.isEmpty) return 'Belum dipegang';
    return holderName!;
  }

  /// Porsi ini milik pemanggil dan boleh dibaca.
  ///
  /// Alias tipis untuk [isMe] supaya maksud pemanggil di UI terbaca jelas;
  /// keputusannya tetap [isMe], bukan [status].
  bool get canRead => isMe;

  KhatamRelaySlot copyWith({
    RelayStatus? status,
    String? holderName,
    bool? isMe,
    bool? isHidden,
    bool? isOpenForRelay,
  }) {
    return KhatamRelaySlot(
      id: id,
      dayNumber: dayNumber,
      date: date,
      timeRange: timeRange,
      verseRange: verseRange,
      start: start,
      end: end,
      verseCount: verseCount,
      status: status ?? this.status,
      holderName: holderName ?? this.holderName,
      isMe: isMe ?? this.isMe,
      isHidden: isHidden ?? this.isHidden,
      isOpenForRelay: isOpenForRelay ?? this.isOpenForRelay,
    );
  }

  @override
  List<Object?> get props => [
    id,
    dayNumber,
    date,
    timeRange,
    verseRange,
    start,
    end,
    verseCount,
    status,
    holderName,
    isMe,
    isHidden,
    isOpenForRelay,
  ];
}
