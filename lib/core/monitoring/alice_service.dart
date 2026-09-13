import 'package:flutter_alice/alice.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:injectable/injectable.dart';

import '../constants/app_env.dart';

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

class _MyAlice {
  _MyAlice._();
  static final _MyAlice instance = _MyAlice._();

  Alice? alice;
  bool _initialized = false;

  void init() {
    if (_initialized) return;
    _initialized = true;

    if (!AppEnv.isProd) {
      alice = Alice(
        navigatorKey: navigatorKey,
        showNotification: true,
        showInspectorOnShake: true,
        notificationIcon: '@mipmap/ic_launcher',
      );
    } else {
      alice = null;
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
    if (isEnabled && alice != null) {
      dio.interceptors.add(alice!.getDioInterceptor());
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
    // Non-HTTP logging is handled via Crashlytics and debug print
  }
}
