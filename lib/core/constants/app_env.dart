enum EnvironmentType { uat, prod, local }

class AppEnv {
  const AppEnv._();

  // Compile-time environment flags via --dart-define or --dart-define-from-file
  static const String _env = String.fromEnvironment('ENV', defaultValue: 'uat');
  static const String baseUrl = String.fromEnvironment(
    'BASE_URL',
    defaultValue: '',
  );
  static const String _customWebBaseUrl = String.fromEnvironment(
    'WEB_BASE_URL',
    defaultValue: '',
  );
  static const String appKey = String.fromEnvironment(
    'APP_KEY',
    defaultValue: 'qurafy_client_dev',
  );
  static const String appSecret = String.fromEnvironment(
    'APP_SECRET',
    defaultValue: 'secret',
  );

  static EnvironmentType get environment {
    switch (_env.toLowerCase()) {
      case 'prod':
      case 'production':
        return EnvironmentType.prod;
      case 'local':
      case 'dev':
        return EnvironmentType.local;
      case 'uat':
      default:
        return EnvironmentType.uat;
    }
  }

  static bool get isProd => environment == EnvironmentType.prod;
  static bool get isUat => environment == EnvironmentType.uat;
  static bool get isLocal => environment == EnvironmentType.local;

  /// Basis URL website Qurafy — dipakai halaman legal (privasi & ketentuan).
  ///
  /// Bisa dipaksa lewat `--dart-define=WEB_BASE_URL=...` tanpa mengubah
  /// `BASE_URL` API. UAT & prod untuk sementara memakai domain yang sama.
  static String get webBaseUrl => _customWebBaseUrl.isNotEmpty
      ? _customWebBaseUrl
      : 'https://www.qurafy.site';

  /// Domain pendek tanpa skema dan `www.`, mis. `qurafy.site` untuk label
  /// tautan undangan. Diturunkan dari [webBaseUrl] agar tidak pernah kosong.
  static String get shortWebBaseUrl =>
      webBaseUrl.replaceFirst(RegExp(r'^https?://(www\.)?'), '');
}
