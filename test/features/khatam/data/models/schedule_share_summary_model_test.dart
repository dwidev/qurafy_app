import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/features/khatam/data/models/khatam_schedule_share_summary_model.dart';
import 'package:qurafy_app/features/khatam_group/data/models/relay_slot_share_summary_model.dart';

const Map<String, dynamic> _start = {
  'page': 22,
  'surah': 2,
  'verse': 1,
  'juz': 1,
  'surahNameId': 'Al-Baqarah',
  'surahNameArabic': 'البقرة',
};

const Map<String, dynamic> _end = {
  'page': 23,
  'surah': 2,
  'verse': 20,
  'juz': 1,
  'surahNameId': 'Al-Baqarah',
  'surahNameArabic': 'البقرة',
};

const Map<String, dynamic> _summary = {
  'sessionCount': 2,
  'totalDuration': {'seconds': 900, 'minutes': 15, 'hours': 0.3},
  'lastReadPosition': _end,
  'resumePosition': null,
};

void main() {
  test('jadwal personal (§3.19) memakai menit & posisi dari server', () {
    final summary = KhatamScheduleShareSummaryModel.fromJson({
      'scheduleId': 'sch-1',
      'planId': 'plan-1',
      'planName': 'Khatam Ramadhan',
      'dayNumber': 12,
      'startPosition': _start,
      'endPosition': _end,
      'verseCount': 20,
      'status': 'completed',
      'sessionSummary': _summary,
    });

    expect(summary.dayNumber, 12);
    expect(summary.totalDurationMinutes, 15);
    expect(summary.startPosition.surahNameId, 'Al-Baqarah');
    expect(summary.endPosition.verse, 20);
    expect(summary.sourceName, 'Khatam Ramadhan');
  });

  test('jadwal personal tanpa sesi tidak mengarang menit', () {
    final summary = KhatamScheduleShareSummaryModel.fromJson({
      'scheduleId': 'sch-1',
      'dayNumber': 12,
      'startPosition': _start,
      'endPosition': _end,
      'sessionSummary': null,
    });

    expect(summary.totalDurationMinutes, isNull);
  });

  test('jadwal belum tuntas memakai lastReadPosition, bukan target akhir', () {
    final summary = KhatamScheduleShareSummaryModel.fromJson({
      'scheduleId': 'sch-1',
      'dayNumber': 12,
      'startPosition': _start,
      'endPosition': _end,
      'status': 'today',
      'sessionSummary': {
        ..._summary,
        'lastReadPosition': {
          'page': 22,
          'surah': 2,
          'verse': 5,
          'juz': 1,
          'surahNameId': 'Al-Baqarah',
          'surahNameArabic': 'البقرة',
        },
      },
    });

    expect(summary.isCompleted, isFalse);
    expect(summary.shareEndPosition.verse, 5);
  });

  test('jadwal tuntas memakai endPosition target', () {
    final summary = KhatamScheduleShareSummaryModel.fromJson({
      'scheduleId': 'sch-1',
      'dayNumber': 12,
      'startPosition': _start,
      'endPosition': _end,
      'status': 'completed',
      'sessionSummary': {
        ..._summary,
        'lastReadPosition': {
          'page': 22,
          'surah': 2,
          'verse': 5,
          'juz': 1,
          'surahNameId': 'Al-Baqarah',
          'surahNameArabic': 'البقرة',
        },
      },
    });

    expect(summary.isCompleted, isTrue);
    expect(summary.shareEndPosition.verse, 20);
  });

  test('porsi relay (§3.20.23) membawa nama grup dan menit sesi', () {
    final summary = RelaySlotShareSummaryModel.fromJson({
      'groupId': 'grp-1',
      'groupName': 'Khatam Keluarga',
      'slotId': 'slot-3',
      'dayNumber': 4,
      'date': '2026-10-12',
      'timeRange': '07:00 – 09:00',
      'verseRange': 'Al-Baqarah 1 – 20',
      'start': _start,
      'end': _end,
      'verseCount': 20,
      'status': 'done',
      'sessionSummary': _summary,
    });

    expect(summary.sourceName, 'Khatam Keluarga');
    expect(summary.dayNumber, 4);
    expect(summary.totalDurationMinutes, 15);
    expect(summary.endPosition.page, 23);
  });

  test('porsi relay belum tuntas memakai lastReadPosition', () {
    final summary = RelaySlotShareSummaryModel.fromJson({
      'groupId': 'grp-1',
      'groupName': 'Khatam Keluarga',
      'slotId': 'slot-3',
      'dayNumber': 4,
      'start': _start,
      'end': _end,
      'status': 'taken',
      'sessionSummary': {
        ..._summary,
        'lastReadPosition': {
          'page': 22,
          'surah': 2,
          'verse': 7,
          'juz': 1,
          'surahNameId': 'Al-Baqarah',
          'surahNameArabic': 'البقرة',
        },
      },
    });

    expect(summary.isCompleted, isFalse);
    expect(summary.shareEndPosition.verse, 7);
  });
}
