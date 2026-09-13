import 'package:dio/dio.dart';
import 'package:flutter_timezone/flutter_timezone.dart';

class TimezoneInterceptor extends Interceptor {
  static String? _cachedTimezone;

  static Future<String> resolveClientTimezone() async {
    if (_cachedTimezone != null && _cachedTimezone!.isNotEmpty) {
      return _cachedTimezone!;
    }
    try {
      final timezoneInfo = await FlutterTimezone.getLocalTimezone();
      _cachedTimezone = timezoneInfo.identifier;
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
