import 'package:equatable/equatable.dart';

/// Jenis ibadah harian pada check-in Mode Ramadan.
enum RamadanCheckInType { tilawah, puasa, tarawih }

/// Catatan aktivitas dan check-in untuk satu hari Ramadan (hari ke-1 sampai 30).
class RamadanDayRecord extends Equatable {
  final int day;
  final bool tilawahDone;
  final bool puasaDone;
  final bool tarawihDone;
  final int pagesRead;
  final int targetPages;

  const RamadanDayRecord({
    required this.day,
    required this.tilawahDone,
    required this.puasaDone,
    required this.tarawihDone,
    required this.pagesRead,
    required this.targetPages,
  });

  /// Hari dianggap tuntas bila tilawah harian sudah ditandai selesai.
  bool get isCompleted => tilawahDone;

  /// Jumlah item check-in yang sudah ditandai selesai pada hari ini (0–3).
  int get completedChecksCount =>
      (tilawahDone ? 1 : 0) + (puasaDone ? 1 : 0) + (tarawihDone ? 1 : 0);

  /// Membuat salinan catatan hari dengan perubahan tertentu.
  RamadanDayRecord copyWith({
    int? day,
    bool? tilawahDone,
    bool? puasaDone,
    bool? tarawihDone,
    int? pagesRead,
    int? targetPages,
  }) {
    return RamadanDayRecord(
      day: day ?? this.day,
      tilawahDone: tilawahDone ?? this.tilawahDone,
      puasaDone: puasaDone ?? this.puasaDone,
      tarawihDone: tarawihDone ?? this.tarawihDone,
      pagesRead: pagesRead ?? this.pagesRead,
      targetPages: targetPages ?? this.targetPages,
    );
  }

  @override
  List<Object?> get props => [
    day,
    tilawahDone,
    puasaDone,
    tarawihDone,
    pagesRead,
    targetPages,
  ];
}
