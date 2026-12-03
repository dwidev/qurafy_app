import 'package:dio/dio.dart';

import '../localization/app_language.dart';

/// Mengirim bahasa antarmuka aktif lewat header `Accept-Language`.
///
/// Backend memakainya untuk konten dinamis dan push notification. Bahasa
/// dibaca lewat callback supaya interceptor tidak bergantung pada `get_it`
/// dan tetap mudah diuji.
class LanguageInterceptor extends Interceptor {
  LanguageInterceptor(this._language);

  final AppLanguage Function() _language;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    options.headers['Accept-Language'] = _language().code;
    handler.next(options);
  }
}
