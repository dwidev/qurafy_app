import 'package:dio/dio.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/network/error/exceptions.dart';

abstract class GoldPriceRemoteDataSource {
  /// Harga emas spot dalam rupiah per troy ounce.
  Future<double> getIdrPerOunce();
}

/// Sumber harga emas pasar dari feed goldprice.org.
///
/// Memakai [Dio] sendiri, bukan `DioClient`: klien internal menempelkan
/// Authorization, X-Basic-Auth, dan X-Timezone ke setiap request, dan header
/// itu tidak boleh ikut terkirim ke pihak ketiga.
@LazySingleton(as: GoldPriceRemoteDataSource)
class GoldPriceRemoteDataSourceImpl implements GoldPriceRemoteDataSource {
  static const String _url = 'https://data-asg.goldprice.org/dbXRates/IDR';

  final Dio _dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 10),
      // Endpoint ini menolak request tanpa UA/Referer browser.
      headers: const {
        'User-Agent':
            'Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) '
            'AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0 Safari/537.36',
        'Referer': 'https://goldprice.org/',
        'Accept': 'application/json',
      },
    ),
  );

  @override
  Future<double> getIdrPerOunce() async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(_url);
      final items = response.data?['items'];
      final firstItem = items is List && items.isNotEmpty ? items.first : null;
      final price = firstItem is Map
          ? (firstItem['xauPrice'] as num?)?.toDouble()
          : null;
      if (price == null) {
        throw const ServerException(
          message: '',
          code: 'ZAKAT_GOLD_PRICE_UNAVAILABLE',
        );
      }
      return price;
    } on DioException catch (error) {
      final isConnectionError =
          error.type == DioExceptionType.connectionTimeout ||
          error.type == DioExceptionType.sendTimeout ||
          error.type == DioExceptionType.receiveTimeout ||
          error.type == DioExceptionType.connectionError;
      if (isConnectionError) {
        throw const NetworkException(message: '', code: 'NETWORK_ERROR');
      }
      throw ServerException(
        message: '',
        code: 'ZAKAT_GOLD_PRICE_FETCH_FAILED',
        statusCode: error.response?.statusCode,
      );
    }
  }
}
