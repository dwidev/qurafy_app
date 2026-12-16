import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/features/settings/data/models/user_settings_model.dart';
import 'package:qurafy_app/features/settings/domain/entities/user_settings.dart';

void main() {
  group('UserSettingsModel', () {
    test('membaca preferensi haid dengan default aman', () {
      final model = UserSettingsModel.fromJson({});

      expect(model.haidEnabled, isFalse);
      expect(model.haidQuranNotice, isTrue);
      expect(model.gender, isNull);
      expect(model.dailyTargetMinutes, isNull);
      expect(model.periodLengthDays, 6);
    });

    test('membaca dan mengirim periodLengthDays', () {
      final model = UserSettingsModel.fromJson({'periodLengthDays': 8});
      expect(model.periodLengthDays, 8);
      expect(model.toJson()['periodLengthDays'], 8);
    });

    test('toJson selalu mengirim gender dan target nullable', () {
      final json = const UserSettingsModel().toJson();

      expect(json.containsKey('gender'), isTrue);
      expect(json['gender'], isNull);
      expect(json.containsKey('dailyTargetMinutes'), isTrue);
      expect(json['haidEnabled'], isFalse);
      expect(json['haidQuranNotice'], isTrue);
      expect(json['periodLengthDays'], 6);
    });

    test('copyWith bisa mengosongkan gender dan target', () {
      const settings = UserSettings(gender: 'female', dailyTargetMinutes: 30);

      final cleared = settings.copyWith(
        clearGender: true,
        clearDailyTargetMinutes: true,
      );

      expect(cleared.gender, isNull);
      expect(cleared.dailyTargetMinutes, isNull);
    });
  });
}
