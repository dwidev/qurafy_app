import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:injectable/injectable.dart';
import 'package:shared_preferences/shared_preferences.dart';

@module
abstract class RegisterModule {
  @lazySingleton
  Dio get dio => Dio();

  /// Token dan master key tidak boleh ikut backup terenkripsi/iCloud atau
  /// berpindah perangkat. Android memakai AES-GCM + RSA-OAEP dan tidak
  /// auto-reset seluruh storage saat satu key rusak (`resetOnError: false`)
  /// supaya key refleksi pengguna lain tidak ikut terhapus; pemulihan khusus
  /// key token dilakukan di `AuthLocalDataSourceImpl`.
  @lazySingleton
  FlutterSecureStorage get secureStorage => const FlutterSecureStorage(
    aOptions: AndroidOptions(
      resetOnError: false,
      migrateOnAlgorithmChange: true,
      migrateWithBackup: false,
    ),
    iOptions: IOSOptions(
      accessibility: KeychainAccessibility.first_unlock_this_device,
    ),
  );

  @preResolve
  Future<SharedPreferences> get sharedPreferences =>
      SharedPreferences.getInstance();

  @lazySingleton
  FirebaseAuth get firebaseAuth => FirebaseAuth.instance;

  @lazySingleton
  GoogleSignIn get googleSignIn =>
      // google_sign_in on Android returns a null idToken unless a server client
      // is named, and Firebase Auth cannot sign in from an access token alone.
      GoogleSignIn(
        scopes: const ['email', 'profile'],
        serverClientId: _googleWebClientId,
      );

  // Web OAuth client of the Firebase project, shared by both flavors. Not a
  // secret: it ships inside google-services.json anyway.
  static const String _googleWebClientId =
      '399626238775-p3qcvo8o5g01u15fefu4j8tqbubochg9.apps.googleusercontent.com';
}
