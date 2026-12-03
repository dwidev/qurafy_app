import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/core/localization/app_language.dart';

void main() {
  test('kode bahasa dan server saling cocok', () {
    expect(AppLanguage.id.serverCode, 'id');
    expect(AppLanguage.en.serverCode, 'en');

    expect(AppLanguage.fromServerCode('id'), AppLanguage.id);
    expect(AppLanguage.fromServerCode('en'), AppLanguage.en);
  });

  test('nilai server tak dikenal jatuh ke id, bukan ke default app', () {
    expect(AppLanguage.fromServerCode(null), AppLanguage.id);
    expect(AppLanguage.fromServerCode(''), AppLanguage.id);
    expect(AppLanguage.fromServerCode('fr'), AppLanguage.id);
    expect(AppLanguage.fromServerCode('EN'), AppLanguage.id);
  });
}
