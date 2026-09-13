import 'package:firebase_auth/firebase_auth.dart';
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
          message: 'Sign-in Google dibatalkan oleh pengguna.',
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
          message: 'Gagal memperoleh Firebase ID Token.',
        );
      }

      return idToken;
    } on FirebaseAuthException catch (e) {
      throw ServerException(
        message: e.message ?? 'Autentikasi Firebase gagal.',
        code: e.code,
      );
    } catch (e) {
      if (e is UnauthorizedException || e is ServerException) rethrow;
      throw ServerException(message: 'Gagal melakukan otentikasi Google: $e');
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
