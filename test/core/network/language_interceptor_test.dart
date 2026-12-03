import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/core/localization/app_language.dart';
import 'package:qurafy_app/core/network/language_interceptor.dart';

void main() {
  test('mengirim kode bahasa aktif sebagai Accept-Language', () {
    final interceptor = LanguageInterceptor(() => AppLanguage.id);
    final options = RequestOptions(path: '/anything');

    interceptor.onRequest(options, RequestInterceptorHandler());

    expect(options.headers['Accept-Language'], 'id');
  });

  test('mengikuti perubahan bahasa pada setiap request', () {
    var language = AppLanguage.en;
    final interceptor = LanguageInterceptor(() => language);

    final first = RequestOptions(path: '/first');
    interceptor.onRequest(first, RequestInterceptorHandler());
    language = AppLanguage.id;
    final second = RequestOptions(path: '/second');
    interceptor.onRequest(second, RequestInterceptorHandler());

    expect(first.headers['Accept-Language'], 'en');
    expect(second.headers['Accept-Language'], 'id');
  });
}
