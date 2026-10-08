import 'package:equatable/equatable.dart';

import '../../../../features/quran/domain/entities/verse.dart';
import '../../../../features/quran/domain/entities/position.dart';

/// Versi grup dari [ScheduleVerses] — hasil dari endpoint
/// `GET /api/v1/quran/groups/:groupId/relay-slots/:slotId/verses` (§2.9).
///
/// Bentuk `verses` dan `nextVerse` identik dengan jadwal personal; hanya
/// identitasnya berbeda: `groupId` + `slotId` menggantikan `scheduleId`, dan
/// rentang asli porsi (`startPosition`/`endPosition`) ikut diembalikan supaya
/// klien tidak perlu menyimpannya terpisah.
class GroupRelaySlotVerses extends Equatable {
  final String groupId;
  final String slotId;
  final Position startPosition;
  final Position endPosition;
  final int totalVerses;
  final List<Verse> verses;
  final NextVerseSlot? nextVerse;

  const GroupRelaySlotVerses({
    required this.groupId,
    required this.slotId,
    required this.startPosition,
    required this.endPosition,
    required this.totalVerses,
    required this.verses,
    this.nextVerse,
  });

  @override
  List<Object?> get props => [
    groupId,
    slotId,
    startPosition,
    endPosition,
    totalVerses,
    verses,
    nextVerse,
  ];
}

/// Pasangan [NextVerse] untuk jalur grup. Bentuknya sama persis dengan
/// `ScheduleVerses.nextVerse` (§2.5), dipisahkan agar entity grup tidak bergantung
/// pada entity jadwal personal.
class NextVerseSlot extends Equatable {
  final int page;
  final int surah;
  final int verse;
  final int juz;
  final String surahName;
  final String? surahNameArabic;
  final String textUthmani;
  final String? translation;
  final bool? bismillahPre;

  const NextVerseSlot({
    required this.page,
    required this.surah,
    required this.verse,
    required this.juz,
    required this.surahName,
    this.surahNameArabic,
    required this.textUthmani,
    this.translation,
    this.bismillahPre,
  });

  @override
  List<Object?> get props => [
    page,
    surah,
    verse,
    juz,
    surahName,
    surahNameArabic,
    textUthmani,
    translation,
    bismillahPre,
  ];
}
