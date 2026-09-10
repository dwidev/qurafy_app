import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_alice/alice.dart';
import 'package:flutter_alice/model/alice_http_call.dart';
import 'package:flutter_alice/model/alice_http_error.dart';
import 'package:flutter_alice/model/alice_http_request.dart';
import 'package:flutter_alice/model/alice_http_response.dart';
import 'package:injectable/injectable.dart';

import '../constants/api_endpoints.dart';

@lazySingleton
class AliceService {
  final Alice? _alice;
  static final GlobalKey<NavigatorState> defaultNavigatorKey =
      GlobalKey<NavigatorState>();
  static int _callIdCounter = 10000;

  AliceService()
    : _alice = (ApiEndpoints.environment != AppEnvironment.prod)
          ? Alice(
              showNotification: true,
              showInspectorOnShake: true,
              darkTheme: true,
            )
          : null;

  GlobalKey<NavigatorState> get navigatorKey =>
      _alice?.getNavigatorKey() ?? defaultNavigatorKey;

  Interceptor? get dioInterceptor => _alice?.getDioInterceptor();

  bool get isEnabled => _alice != null;

  void logUseCase({
    required String useCaseName,
    required dynamic params,
    dynamic result,
    dynamic error,
    int? durationMs,
  }) {
    if (_alice == null) return;

    try {
      final call = AliceHttpCall(++_callIdCounter);
      call.client = "UseCase";
      call.method = "USECASE";
      call.server = "domain.usecase";
      call.endpoint = "/$useCaseName";
      call.uri = "usecase://$useCaseName";
      call.duration = durationMs ?? 0;
      call.loading = false;

      call.request = AliceHttpRequest()
        ..headers = {'Type': 'Domain UseCase'}
        ..body = params?.toString() ?? 'NoParams';

      if (error != null) {
        call.response = AliceHttpResponse()
          ..status = 500
          ..body = error.toString();
        call.error = AliceHttpError()..error = error;
      } else {
        call.response = AliceHttpResponse()
          ..status = 200
          ..body = result?.toString() ?? 'Success';
      }

      _alice.addHttpCall(call);
    } catch (_) {
      // Best effort logging
    }
  }
}
