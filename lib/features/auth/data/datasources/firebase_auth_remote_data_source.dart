import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/services.dart' show PlatformException;
import 'package:google_sign_in/google_sign_in.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/network/error/exceptions.dart';

abstract class FirebaseAuthRemoteDataSource {
  Future<String> getFirebaseIdToken();
  Future<void> signOut();
}

@LazySingleton(as: FirebaseAuthRemoteDataSource)
class FirebaseAuthRemoteDataSourceImpl implements FirebaseAuthRemoteDataSource {
  final FirebaseAuth _firebaseAuth;
  final GoogleSignIn _googleSignIn;

  const FirebaseAuthRemoteDataSourceImpl(
    this._firebaseAuth,
    this._googleSignIn,
  );

  @override
  Future<String> getFirebaseIdToken() async {
    try {
      final googleUser = await _googleSignIn.signIn();
      if (googleUser == null) {
        throw const UnauthorizedException(
          message: 'Google sign-in cancelled.',
          code: 'AUTH_SIGN_IN_CANCELLED',
        );
      }

      final googleAuth = await googleUser.authentication;
      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      final userCredential = await _firebaseAuth.signInWithCredential(
        credential,
      );
      final idToken = await userCredential.user?.getIdToken();

      if (idToken == null || idToken.isEmpty) {
        throw const ServerException(
          message: 'Could not get the Firebase ID token.',
          code: 'AUTH_ID_TOKEN_MISSING',
        );
      }

      return idToken;
    } on PlatformException catch (e) {
      throw ServerException(
        message: 'Google sign-in failed.',
        code: _googleSignInErrorCode(e),
      );
    } on FirebaseAuthException {
      // Firebase codes (e.g. `invalid-credential`) are not stable UI codes;
      // map every one to the localizable sign-in failure.
      throw const ServerException(
        message: 'Firebase authentication failed.',
        code: 'AUTH_SIGN_IN_FAILED',
      );
    } catch (e) {
      if (e is UnauthorizedException || e is ServerException) rethrow;
      throw const ServerException(
        message: 'Google sign-in failed. Try again.',
        code: 'AUTH_SIGN_IN_FAILED',
      );
    }
  }

  /// Menerjemahkan kegagalan plugin Google Sign-In menjadi kode stabil yang
  /// dilokalkan oleh UI, alih-alih dump platform mentah.
  static String _googleSignInErrorCode(PlatformException e) {
    final reason = '${e.message ?? ''} ${e.details ?? ''}'.toLowerCase();
    if (reason.contains('access_denied')) {
      return 'AUTH_ACCESS_DENIED';
    }
    switch (e.code) {
      case 'sign_in_canceled':
        return 'AUTH_SIGN_IN_CANCELLED';
      case 'network_error':
        return 'AUTH_NETWORK_ERROR';
      case 'sign_in_required':
        return 'AUTH_SESSION_EXPIRED';
      default:
        return 'AUTH_SIGN_IN_FAILED';
    }
  }

  @override
  Future<void> signOut() async {
    try {
      await _googleSignIn.signOut();
      await _firebaseAuth.signOut();
    } catch (_) {
      // Best effort sign-out
    }
  }
}
