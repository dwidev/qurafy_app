import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/core/security/reflection_cipher_service.dart';
import 'package:qurafy_app/features/auth/domain/entities/auth_token.dart';
import 'package:qurafy_app/features/auth/domain/entities/user.dart';
import 'package:qurafy_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:qurafy_app/features/auth/domain/usecases/get_current_user_use_case.dart';
import 'package:qurafy_app/features/weekly_recap/data/models/weekly_recap_model.dart';
import 'package:qurafy_app/features/weekly_recap/domain/entities/weekly_recap.dart';
import 'package:qurafy_app/features/weekly_recap/domain/repositories/weekly_recap_repository.dart';
import 'package:qurafy_app/features/weekly_recap/domain/usecases/get_weekly_recap_use_case.dart';

class _FakeRepository implements WeeklyRecapRepository {
  _FakeRepository(this.recap);

  final WeeklyRecap recap;

  @override
  Future<WeeklyRecap> getWeeklyRecap({required String weekStart}) async =>
      recap;

  @override
  Future<bool> isDismissed(String weekStart) async => false;

  @override
  Future<void> markDismissed(String weekStart) async {}
}

class _FakeCipher implements ReflectionCipherService {
  _FakeCipher({this.result, this.fail = false});

  final String? result;
  final bool fail;

  /// Argumen yang diterima `decrypt`, dicatat agar bisa diverifikasi.
  String? lastEncryptedContent;
  String? lastIv;

  @override
  Future<String> decrypt({
    required String encryptedContent,
    required String encryptionIv,
    required String userId,
  }) async {
    lastEncryptedContent = encryptedContent;
    lastIv = encryptionIv;
    if (fail) throw Exception('kunci hilang');
    return result ?? '';
  }

  @override
  Future<EncryptedReflectionPayload> encrypt({
    required String plainText,
    required String userId,
  }) async => throw UnimplementedError();

  @override
  Future<List<int>> getOrCreateMasterKey(String userId) async => const [];

  @override
  Future<void> deleteMasterKey(String userId) async {}
}

class _FakeAuthRepository implements AuthRepository {
  _FakeAuthRepository(this._user);

  final User? _user;

  @override
  Future<User?> getCurrentUser() async => _user;

  @override
  Future<User> signInWithGoogle() async => throw UnimplementedError();

  @override
  Future<AuthToken> refreshToken(String refreshToken) async =>
      throw UnimplementedError();

  @override
  Future<void> logout() async {}

  @override
  Future<bool> isAuthenticated() async => _user != null;
}

User _user() => const User(
  id: 'user-1',
  firebaseUid: 'fb-1',
  name: 'Penguji',
  email: 'a@b.c',
);

WeeklyRecap _recapWithReflections({
  bool personalEncrypted = true,
  bool groupEncrypted = false,
}) {
  Map<String, dynamic> dur(int minutes) => {
    'seconds': minutes * 60,
    'minutes': minutes,
    'hours': (minutes / 60 * 10).round() / 10,
  };

  return WeeklyRecapModel.fromJson({
    'weekStart': '2026-09-28',
    'weekEnd': '2026-10-04',
    'weekLabel': '28 Sep - 4 Okt 2026',
    'isEmpty': false,
    'totalReading': dur(25),
    'totalPersonalReading': dur(20),
    'totalGroupReading': dur(5),
    'totalPagesRead': 30,
    'activeDays': 1,
    'completedDays': 1,
    'targetMetDays': 1,
    'missedDays': 0,
    'pausedDays': 0,
    'dailyBreakdown': [
      {
        'date': '2026-09-28',
        'dayName': 'Sen',
        'status': 'completed',
        'duration': dur(20),
        'groupDuration': dur(5),
        'pagesRead': 24,
        'groupPagesRead': 6,
        'isTargetMet': true,
        'schedules': [
          {
            'scope': 'personal',
            'planName': 'Khatam Ramadhan #1',
            'duration': dur(20),
            'pagesRead': 24,
            'sessionCount': 2,
            'reflection': {
              'feelingEmoji': '🤲',
              'feelingLabel': 'Tenang',
              if (personalEncrypted) 'encryptedContent': 'cipher-personal',
              if (personalEncrypted) 'encryptionIv': 'iv-personal',
            },
          },
          {
            'scope': 'group',
            'planName': 'Khatam Bareng Keluarga',
            'duration': dur(5),
            'pagesRead': 6,
            'sessionCount': 1,
            'reflection': {
              'feelingEmoji': '🙂',
              'feelingLabel': 'Biasa',
              if (groupEncrypted) 'encryptedContent': 'cipher-group',
              if (groupEncrypted) 'encryptionIv': 'iv-group',
            },
          },
        ],
      },
    ],
  });
}

/// Menjalankan use case dan mengembalikan rekap hasilnya, gagal-keras bila
/// use case mengembalikan `Left` — test di sini hanya peduli jalur sukses.
Future<WeeklyRecap> _run(WeeklyRecap recap, _FakeCipher cipher) async {
  final useCase = GetWeeklyRecapUseCase(
    _FakeRepository(recap),
    cipher,
    GetCurrentUserUseCase(_FakeAuthRepository(_user())),
  );
  final result = await useCase(GetWeeklyRecapParams(weekStart: '2026-09-28'));
  return result.fold(
    (failure) => throw StateError('use case gagal: $failure'),
    (value) => value,
  );
}

void main() {
  group('GetWeeklyRecapUseCase dekripsi refleksi', () {
    test('menempelkan hasil dekripsi ke entri jadwal personal', () async {
      final cipher = _FakeCipher(result: 'Isi refleksi asli');
      final recap = await _run(_recapWithReflections(), cipher);

      final personal = recap.dailyBreakdown.first.personalSchedule!;
      expect(personal.reflection!.note, 'Isi refleksi asli');
      expect(personal.reflection!.feelingLabel, 'Tenang');
    });

    test(
      'memakai ciphertext milik jadwal personal, bukan milik grup',
      () async {
        final cipher = _FakeCipher(result: 'Isi refleksi asli');
        await _run(
          _recapWithReflections(personalEncrypted: true, groupEncrypted: true),
          cipher,
        );

        expect(cipher.lastEncryptedContent, 'cipher-personal');
        expect(cipher.lastIv, 'iv-personal');
      },
    );

    test('entri grup tidak ikut diisi catatan personal', () async {
      final cipher = _FakeCipher(result: 'Isi refleksi asli');
      final recap = await _run(
        _recapWithReflections(personalEncrypted: true, groupEncrypted: false),
        cipher,
      );

      final group = recap.dailyBreakdown.first.groupSchedule!;
      expect(group.reflection!.note, isNull);
    });

    test('kegagalan dekripsi tidak menggagalkan seluruh rekap', () async {
      final cipher = _FakeCipher(fail: true);
      final recap = await _run(_recapWithReflections(), cipher);

      final personal = recap.dailyBreakdown.first.personalSchedule!;
      expect(personal.reflection!.note, isNull);
      // Data lain tetap utuh.
      expect(personal.planName, 'Khatam Ramadhan #1');
      expect(personal.duration.minutes, 20);
    });

    test('tanpa ciphertext, cipher tidak dipanggil sama sekali', () async {
      final cipher = _FakeCipher(result: 'tidak dipakai');
      final recap = await _run(
        _recapWithReflections(personalEncrypted: false),
        cipher,
      );

      expect(cipher.lastEncryptedContent, isNull);
      expect(recap.dailyBreakdown.first.personalSchedule, isNotNull);
    });
  });
}
