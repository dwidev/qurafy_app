import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/features/khatam_group/data/models/requests/create_group_request_model.dart';
import 'package:qurafy_app/features/khatam_group/domain/repositories/khatam_group_repository.dart';

/// Payload `POST /groups` (`docs/api-contract.md` §3.20.2).
void main() {
  group('CreateGroupRequestModel.fromDomain', () {
    test('memetakan params lengkap termasuk startDate & autoJoin', () {
      final model = CreateGroupRequestModel.fromDomain(
        const CreateGroupParams(
          name: 'Khatam Keluarga',
          targetDate: '2026-10-06',
          timezone: 'Asia/Jakarta',
          inviteUserIds: ['u-aisyah'],
          startDate: '2026-09-20',
          autoJoin: true,
        ),
      );

      expect(model.name, 'Khatam Keluarga');
      expect(model.mode, 'estafet');
      expect(model.targetDate, '2026-10-06');
      expect(model.timezone, 'Asia/Jakarta');
      expect(model.inviteUserIds, ['u-aisyah']);
      expect(model.startDate, '2026-09-20');
      expect(model.autoJoin, isTrue);
    });
  });

  group('CreateGroupRequestModel.toJson', () {
    test('startDate & autoJoin ikut terkirim bila diisi', () {
      final json = CreateGroupRequestModel(
        name: 'Grup',
        targetDate: '2026-10-06',
        startDate: '2026-09-20',
        autoJoin: true,
        inviteUserIds: const ['u-1'],
      ).toJson();

      expect(json['startDate'], '2026-09-20');
      expect(json['autoJoin'], isTrue);
      expect(json['inviteUserIds'], ['u-1']);
      expect(json['mode'], 'estafet');
    });

    test('startDate kosong → tak dikirim (server artikan "hari ini")', () {
      final json = CreateGroupRequestModel(
        name: 'Grup',
        targetDate: '2026-10-06',
      ).toJson();

      expect(json.containsKey('startDate'), isFalse);
    });

    test('autoJoin false → tak dikirim (bawaan server false)', () {
      final json = CreateGroupRequestModel(
        name: 'Grup',
        targetDate: '2026-10-06',
      ).toJson();

      expect(json.containsKey('autoJoin'), isFalse);
    });

    test('timezone selalu terkirim sebagai nama IANA', () {
      final json = CreateGroupRequestModel(
        name: 'Grup',
        targetDate: '2026-10-06',
        timezone: 'Asia/Makassar',
      ).toJson();

      expect(json['timezone'], 'Asia/Makassar');
    });

    // Kontrak §3.20.2: default server `Asia/Jakarta`. Klien meniru itu supaya
    // payload tak pernah memakai `UTC` (zona valid tapi bukan zona rumah).
    test('timezone bawaan → Asia/Jakarta, bukan UTC', () {
      final json = CreateGroupRequestModel(
        name: 'Grup',
        targetDate: '2026-10-06',
      ).toJson();

      expect(json['timezone'], 'Asia/Jakarta');
    });
  });
}
