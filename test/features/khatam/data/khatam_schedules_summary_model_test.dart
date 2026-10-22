import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/features/khatam/data/models/khatam_schedules_summary_model.dart';

void main() {
  group('KhatamSchedulesSummaryModel', () {
    test('membaca remaining dan hasNext untuk mengemudikan pagination', () {
      final summary = KhatamSchedulesSummaryModel.fromJson(const {
        'total': 30,
        'upcoming': 29,
        'completed': 1,
        'remaining': 27,
        'hasNext': true,
      });

      expect(summary.total, 30);
      expect(summary.remaining, 27);
      expect(summary.hasNext, isTrue);
    });

    test('sisa hari <= 10 ditandai hasNext=false oleh server', () {
      final summary = KhatamSchedulesSummaryModel.fromJson(const {
        'total': 30,
        'upcoming': 3,
        'completed': 27,
        'remaining': 8,
        'hasNext': false,
      });

      expect(summary.remaining, 8);
      expect(summary.hasNext, isFalse);
    });

    test('field baru absen tidak membuat pagination memanggil terus', () {
      // Response lama (tanpa remaining/hasNext): berhenti di halaman pertama
      // lebih aman daripada memanggil §3.9 tanpa henti.
      final summary = KhatamSchedulesSummaryModel.fromJson(const {
        'total': 30,
        'upcoming': 29,
        'completed': 1,
      });

      expect(summary.remaining, 0);
      expect(summary.hasNext, isFalse);
    });

    test('round-trip toJson mempertahankan remaining dan hasNext', () {
      const model = KhatamSchedulesSummaryModel(
        total: 30,
        upcoming: 29,
        completed: 1,
        remaining: 27,
        hasNext: true,
      );

      final json = model.toJson();
      expect(json['remaining'], 27);
      expect(json['hasNext'], isTrue);

      final parsed = KhatamSchedulesSummaryModel.fromJson(json);
      expect(parsed, model);
    });
  });
}
