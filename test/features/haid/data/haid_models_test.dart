import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/features/haid/data/models/haid_period_model.dart';
import 'package:qurafy_app/features/haid/data/models/haid_end_result_model.dart';
import 'package:qurafy_app/features/haid/data/models/requests/create_haid_period_request_model.dart';
import 'package:qurafy_app/features/haid/data/models/requests/end_haid_period_request_model.dart';
import 'package:qurafy_app/features/haid/data/models/requests/update_haid_period_request_model.dart';

void main() {
  group('HaidPeriodModel', () {
    test('membaca field API dan menormalkan tanggal ke tanggal kalender', () {
      final model = HaidPeriodModel.fromJson({
        'id': 'uuid-1',
        'startedOn': '2026-12-12T00:00:00Z',
        'endedOn': '2026-12-16T00:00:00Z',
        'note': 'catatan',
      });

      expect(model.id, 'uuid-1');
      expect(model.startedOn, DateTime(2026, 12, 12));
      expect(model.endedOn, DateTime(2026, 12, 16));
      expect(model.note, 'catatan');
      expect(model.days, 5);
    });

    test('menolak periode tanpa id valid', () {
      expect(
        () => HaidPeriodModel.fromJson({'id': '', 'startedOn': '2026-12-12'}),
        throwsFormatException,
      );
    });
  });

  group('request model haid', () {
    test(
      'create hanya mengirim field yang terisi dengan format YYYY-MM-DD',
      () {
        final json = CreateHaidPeriodRequestModel.fromDomain(
          startedOn: DateTime(2026, 12, 2),
        ).toJson();

        expect(json, {'startedOn': '2026-12-02'});
      },
    );

    test('update parsial mengirim hanya field yang diberikan', () {
      final json = UpdateHaidPeriodRequestModel.fromDomain(
        endedOn: DateTime(2026, 12, 6),
      ).toJson();

      expect(json, {'endedOn': '2026-12-06'});
    });

    test('selesai haid mengirim endedOn dan planAdjustment', () {
      final json = EndHaidPeriodRequestModel.fromDomain(
        endedOn: DateTime(2026, 12, 14),
        planAdjustment: 'shift',
      ).toJson();

      expect(json, {'endedOn': '2026-12-14', 'planAdjustment': 'shift'});
    });
  });

  group('HaidEndResultModel', () {
    test('membaca periode dan target rencana terbaru dari respons', () {
      final result = HaidEndResultModel.fromJson({
        'period': {
          'id': 'uuid-1',
          'startedOn': '2026-12-10',
          'endedOn': '2026-12-14',
        },
        'plan': {'targetDate': '2027-01-10'},
      });

      expect(result.period.id, 'uuid-1');
      expect(result.period.endedOn, DateTime(2026, 12, 14));
      expect(result.planTargetDate, DateTime(2027, 1, 10));
    });

    test('menolak respons tanpa periode', () {
      expect(
        () => HaidEndResultModel.fromJson({
          'plan': {'targetDate': '2027-01-10'},
        }),
        throwsFormatException,
      );
    });
  });
}
