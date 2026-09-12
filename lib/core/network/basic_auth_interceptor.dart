import 'dart:convert';

import 'package:dio/dio.dart';

import '../constants/app_env.dart';

class BasicAuthInterceptor extends Interceptor {
  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    options.headers['Content-Type'] = 'application/json';
    options.headers['Accept'] = 'application/json';

    final basicAuth = base64Encode(
      utf8.encode('${AppEnv.appKey}:${AppEnv.appSecret}'),
    );
    options.headers['X-Basic-Auth'] = 'Basic $basicAuth';

    handler.next(options);
  }
}
