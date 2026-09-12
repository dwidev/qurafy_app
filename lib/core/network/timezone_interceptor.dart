import 'package:dio/dio.dart';
import 'package:flutter_timezone/flutter_timezone.dart';

class TimezoneInterceptor extends Interceptor {
  static String? _cachedTimezone;

  static Future<String> resolveClientTimezone() async {
    if (_cachedTimezone != null && _cachedTimezone!.isNotEmpty) {
      return _cachedTimezone!;
    }
    try {
      _cachedTimezone = await FlutterTimezone.getLocalTimezone();
      if (_cachedTimezone != null && _cachedTimezone!.isNotEmpty) {
        return _cachedTimezone!;
      }
    } catch (_) {}

    return 'Asia/Jakarta';
  }

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final timezone = await resolveClientTimezone();
    options.headers['X-Timezone'] = timezone;
    handler.next(options);
  }
}
