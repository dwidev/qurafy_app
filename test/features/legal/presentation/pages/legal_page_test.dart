import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/core/constants/app_env.dart';
import 'package:qurafy_app/features/legal/presentation/pages/legal_page.dart';

void main() {
  group('LegalPage URL Generation', () {
    test('buildLegalUrl should format path with lang and theme parameters', () {
      final url = LegalPage.buildLegalUrl(
        path: '/webview/terms',
        language: 'id',
        theme: 'dark',
      );

      expect(url, '${AppEnv.webBaseUrl}/webview/terms?lang=id&theme=dark');
    });

    test('termsUrl should return correct URL with lang and theme', () {
      final url = LegalPage.termsUrl(language: 'en', theme: 'light');

      expect(url, '${AppEnv.webBaseUrl}/webview/terms?lang=en&theme=light');
    });

    test('privacyUrl should return correct URL with lang and theme', () {
      final url = LegalPage.privacyUrl(language: 'id', theme: 'system');

      expect(url, '${AppEnv.webBaseUrl}/webview/privacy?lang=id&theme=system');
    });

    test('buildLegalUrl should handle empty or omitted parameters', () {
      final url = LegalPage.buildLegalUrl(path: '/webview/privacy');

      expect(url, '${AppEnv.webBaseUrl}/webview/privacy');
    });
  });
}
