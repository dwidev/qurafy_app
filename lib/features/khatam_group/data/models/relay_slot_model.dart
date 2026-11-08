import '../../domain/entities/khatam_relay_slot.dart';
import '../../domain/entities/relay_slot_member.dart';

import 'relay_slot_session_summary_model.dart';
import 'verse_position_model.dart';

/// DTO `RelaySlot` (`docs/api-contract.md` §3.20.0).
///
/// Wire mengirim posisi sebagai objek `start`/`end`, bukan field datar, dan
/// pemegang sebagai objek `member` (`RelaySlotMember`).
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
    super.member,
    super.isMe,
    super.isOpenForRelay,
    super.isOverdue,
    super.resumeFrom,
    super.sessionSummary,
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
      member: _memberFromJson(json['member']),
      isMe: json['isMe'] as bool? ?? false,
      isOpenForRelay: json['isOpenForRelay'] as bool? ?? false,
      isOverdue: json['isOverdue'] as bool? ?? false,
      resumeFrom: VersePositionModel.tryFromJson(json['resumeFrom']),
      // Ringkasan sesi porsi (§3.20.3). Objek `null` = porsi belum punya sesi;
      // jangan dinormalkan menjadi objek berisi nol.
      sessionSummary: RelaySlotSessionSummaryModel.tryFromJson(
        json['sessionSummary'],
      ),
    );
  }

  /// Membaca `member` wire (`{ id, name, image }`). `null`/bukan objek → `null`
  /// (belum dipegang).
  static RelaySlotMember? _memberFromJson(Object? raw) {
    if (raw is! Map) return null;
    final id = raw['id'] as String? ?? '';
    final name = raw['name'] as String? ?? '';
    if (id.isEmpty && name.isEmpty) return null;
    return RelaySlotMember(id: id, name: name, image: raw['image'] as String?);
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
      if (member != null)
        'member': {
          'id': member!.id,
          'name': member!.name,
          'image': member!.image,
        },
      'isMe': isMe,
      'isOpenForRelay': isOpenForRelay,
      'isOverdue': isOverdue,
      if (resumeModel != null)
        'resumeFrom': VersePositionModel(
          page: resumeModel.page,
          surah: resumeModel.surah,
          verse: resumeModel.verse,
          juz: resumeModel.juz,
          surahNameId: resumeModel.surahNameId,
          surahNameArabic: resumeModel.surahNameArabic,
        ).toJson(),
      'sessionSummary': sessionSummary == null
          ? null
          : RelaySlotSessionSummaryModel(
              sessionCount: sessionSummary!.sessionCount,
              totalDuration: sessionSummary!.totalDuration,
              lastReadPosition: sessionSummary!.lastReadPosition,
              resumePosition: sessionSummary!.resumePosition,
            ).toJson(),
    };
  }
}

String _formatDate(DateTime d) {
  final month = d.month.toString().padLeft(2, '0');
  final day = d.day.toString().padLeft(2, '0');
  return '${d.year}-$month-$day';
}
