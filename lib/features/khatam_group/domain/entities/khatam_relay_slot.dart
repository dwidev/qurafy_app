import 'package:equatable/equatable.dart';

/// Status satu porsi relay di papan giliran.
///
/// `missed` sengaja netral — bukan "gagal", bukan "kamu lalai"
/// (`docs/khatam-group-ui.md` §7). Tidak ada visual alarm/merah untuknya.
enum RelayStatus {
  scheduled('Terjadwal'),
  running('Sedang berjalan'),
  done('Selesai'),
  missed('Terlewat');

  const RelayStatus(this.label);

  final String label;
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

  /// Rentang ayat, mis. "Al-Baqarah 21 – 141".
  final String verseRange;

  /// Data terstruktur porsi, supaya kartu bisa menampilkan nama surah Arab,
  /// halaman, juz, dan jumlah ayat tanpa mem-parsing [verseRange].
  /// Opsional: sumber data lama mungkin belum mengisinya.
  final int? startSurah;
  final int? startVerse;
  final int? endSurah;
  final int? endVerse;
  final int? startPage;
  final int? endPage;
  final int? startJuz;
  final int? verseCount;

  final RelayStatus status;

  /// Nama pemegang porsi bila consent-nya ada. `null` + [isHidden] `false`
  /// berarti "Belum dipegang".
  final String? holderName;

  /// Pemegang ada tetapi tanpa consent → UI menampilkan "Tersembunyi".
  final bool isHidden;

  /// Porsi terbuka untuk relay → tampilkan tombol "Ambil bagian ini".
  final bool isOpenForRelay;

  const KhatamRelaySlot({
    required this.id,
    required this.dayNumber,
    required this.date,
    required this.timeRange,
    required this.verseRange,
    this.startSurah,
    this.startVerse,
    this.endSurah,
    this.endVerse,
    this.startPage,
    this.endPage,
    this.startJuz,
    this.verseCount,
    required this.status,
    this.holderName,
    this.isHidden = false,
    this.isOpenForRelay = false,
  });

  /// Teks pemegang porsi sesuai aturan tampilan.
  String get holderLabel {
    if (isHidden) return 'Tersembunyi';
    if (holderName == null || holderName!.isEmpty) return 'Belum dipegang';
    return holderName!;
  }

  KhatamRelaySlot copyWith({
    RelayStatus? status,
    String? holderName,
    bool? isHidden,
    bool? isOpenForRelay,
  }) {
    return KhatamRelaySlot(
      id: id,
      dayNumber: dayNumber,
      date: date,
      timeRange: timeRange,
      verseRange: verseRange,
      startSurah: startSurah,
      startVerse: startVerse,
      endSurah: endSurah,
      endVerse: endVerse,
      startPage: startPage,
      endPage: endPage,
      startJuz: startJuz,
      verseCount: verseCount,
      status: status ?? this.status,
      holderName: holderName ?? this.holderName,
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
    startSurah,
    startVerse,
    endSurah,
    endVerse,
    startPage,
    endPage,
    startJuz,
    verseCount,
    status,
    holderName,
    isHidden,
    isOpenForRelay,
  ];
}
