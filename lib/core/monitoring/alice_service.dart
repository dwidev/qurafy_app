import 'package:alice/alice.dart';
import 'package:alice/model/alice_configuration.dart';
import 'package:alice_dio/alice_dio_adapter.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:injectable/injectable.dart';

import '../constants/app_env.dart';

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

class _MyAlice {
  _MyAlice._();
  static final _MyAlice instance = _MyAlice._();

  Alice? alice;
  AliceDioAdapter? dioAdapter;
  bool _initialized = false;

  void init() {
    if (_initialized) return;
    _initialized = true;

    if (!AppEnv.isProd) {
      dioAdapter = AliceDioAdapter();
      alice = Alice(
        configuration: AliceConfiguration(
          navigatorKey: navigatorKey,
          showNotification: true,
          showInspectorOnShake: true,
          notificationIcon: '@mipmap/ic_launcher',
          showShareButton: true,
        ),
      );
      alice!.addAdapter(dioAdapter!);
    } else {
      alice = null;
      dioAdapter = null;
    }
  }
}

@lazySingleton
class AliceService {
  AliceService() {
    _MyAlice.instance.init();
  }

  bool get isEnabled => !AppEnv.isProd;

  Alice? get alice => _MyAlice.instance.alice;

  GlobalKey<NavigatorState> get rootNavigatorKey => navigatorKey;

  /// Memasang interceptor ke instance Dio
  void addInterceptor({required Dio dio}) {
    if (isEnabled && _MyAlice.instance.dioAdapter != null) {
      dio.interceptors.add(_MyAlice.instance.dioAdapter!);
    }
  }

  /// Membuka halaman inspector secara manual via kode
  void showInspector() {
    if (isEnabled && alice != null) {
      alice!.showInspector();
    }
  }

  /// Menambahkan log non-HTTP ke Alice
  void addLog({
    required Object exception,
    required StackTrace? stackTrace,
    required String reason,
  }) {
    if (isEnabled && alice != null && exception is! DioException) {
      alice!.addLog(
        AliceLog(message: reason, error: exception, stackTrace: stackTrace),
      );
    }
  }
}
