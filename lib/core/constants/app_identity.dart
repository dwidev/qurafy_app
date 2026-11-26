/// Identitas aplikasi yang harus sama dengan konfigurasi native: Android
/// `namespace`/`applicationId` di `android/app/build.gradle.kts` dan iOS
/// `PRODUCT_BUNDLE_IDENTIFIER` di `ios/Flutter/*.xcconfig`.
///
/// Flavor UAT memakai prefiks `uat.` pada bundle ID native, jadi nilai di sini
/// hanya untuk prod.
class AppIdentity {
  const AppIdentity._();

  static const String bundleId = 'app.qurafy.quran';

  /// Channel notifikasi Android untuk pemutaran murottal.
  static const String notificationChannelId = '$bundleId.audio';

  /// Nama MethodChannel harus sama persis dengan sisi Kotlin dan Swift.
  static const String focusLockChannel = '$bundleId/focus_lock';
  static const String liveActivityChannel = '$bundleId/live_activity';
  static const String widgetsChannel = '$bundleId/widgets';
}
