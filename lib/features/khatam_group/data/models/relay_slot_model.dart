import '../../domain/entities/khatam_relay_slot.dart';
import 'verse_position_model.dart';

/// DTO `RelaySlot` (`docs/api-contract.md` §3.20.0).
///
/// Wire mengirim posisi sebagai objek `start`/`end`, bukan field datar.
class RelaySlotModel extends KhatamRelaySlot {
  const RelaySlotModel({
    required super.id,
    required super.dayNumber,
    required super.date,
    required super.timeRange,
    required super.verseRange,
    super.start,
    super.end,
    super.verseCount,
    required super.status,
    super.holderName,
    super.isMe,
    super.isHidden,
    super.isOpenForRelay,
    super.resumeFrom,
  });

  factory RelaySlotModel.fromJson(Map<String, dynamic> json) {
    return RelaySlotModel(
      id: json['id'] as String? ?? '',
      dayNumber: json['dayNumber'] as int? ?? 0,
      date: DateTime.tryParse(json['date'] as String? ?? '') ?? DateTime.now(),
      timeRange: json['timeRange'] as String? ?? '',
      verseRange: json['verseRange'] as String? ?? '',
      start: VersePositionModel.tryFromJson(json['start']),
      end: VersePositionModel.tryFromJson(json['end']),
      verseCount: json['verseCount'] as int?,
      status: RelayStatus.fromWire(json['status'] as String?),
      holderName: json['holderName'] as String?,
      isMe: json['isMe'] as bool? ?? false,
      isHidden: json['isHidden'] as bool? ?? false,
      isOpenForRelay: json['isOpenForRelay'] as bool? ?? false,
      resumeFrom: VersePositionModel.tryFromJson(json['resumeFrom']),
    );
  }

  Map<String, dynamic> toJson() {
    final startModel = start;
    final endModel = end;
    final resumeModel = resumeFrom;
    return {
      'id': id,
      'dayNumber': dayNumber,
      'date': _formatDate(date),
      'timeRange': timeRange,
      'verseRange': verseRange,
      if (startModel != null)
        'start': VersePositionModel(
          page: startModel.page,
          surah: startModel.surah,
          verse: startModel.verse,
          juz: startModel.juz,
          surahNameId: startModel.surahNameId,
          surahNameArabic: startModel.surahNameArabic,
        ).toJson(),
      if (endModel != null)
        'end': VersePositionModel(
          page: endModel.page,
          surah: endModel.surah,
          verse: endModel.verse,
          juz: endModel.juz,
          surahNameId: endModel.surahNameId,
          surahNameArabic: endModel.surahNameArabic,
        ).toJson(),
      'verseCount': verseCount,
      'status': status.wireValue,
      'holderName': holderName,
      'isMe': isMe,
      'isHidden': isHidden,
      'isOpenForRelay': isOpenForRelay,
      if (resumeModel != null)
        'resumeFrom': VersePositionModel(
          page: resumeModel.page,
          surah: resumeModel.surah,
          verse: resumeModel.verse,
          juz: resumeModel.juz,
          surahNameId: resumeModel.surahNameId,
          surahNameArabic: resumeModel.surahNameArabic,
        ).toJson(),
    };
  }
}

String _formatDate(DateTime d) {
  final month = d.month.toString().padLeft(2, '0');
  final day = d.day.toString().padLeft(2, '0');
  return '${d.year}-$month-$day';
}
