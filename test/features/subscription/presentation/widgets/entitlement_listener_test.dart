import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/features/auth/domain/entities/user.dart';
import 'package:qurafy_app/features/auth/presentation/bloc/auth_state.dart';
import 'package:qurafy_app/features/subscription/presentation/widgets/entitlement_listener.dart';

void main() {
  group('shouldReactToAuthChange', () {
    const authenticated = Authenticated(user: _unauthPlaceholder);

    test('bereaksi saat pengguna masuk', () {
      expect(shouldReactToAuthChange(const AuthInitial(), authenticated), true);
      expect(
        shouldReactToAuthChange(const Unauthenticated(), authenticated),
        true,
      );
    });

    test('bereaksi saat pengguna keluar walau melewati AuthLoading', () {
      // Inilah bug yang dilaporkan: logout sungguhan berjalan
      // Authenticated → AuthLoading → Unauthenticated. Memeriksa pasangan
      // (prev, curr) melewatkannya karena saat curr menjadi Unauthenticated,
      // prev sudah AuthLoading — bukan Authenticated lagi.
      expect(
        shouldReactToAuthChange(authenticated, const AuthLoading()),
        false,
        reason: 'AuthLoading belum tentu logout, jangan hapus state di sini',
      );
      expect(
        shouldReactToAuthChange(const AuthLoading(), const Unauthenticated()),
        true,
        reason: 'inilah langkah logout yang dulu terlewat',
      );
    });

    test('tidak bereaksi pada transisi yang tidak mengubah sesi', () {
      expect(
        shouldReactToAuthChange(const AuthInitial(), const AuthLoading()),
        false,
      );
      expect(
        shouldReactToAuthChange(
          const AuthFailureState(message: 'gagal'),
          const AuthInitial(),
        ),
        false,
      );
      expect(
        shouldReactToAuthChange(
          authenticated,
          const AuthFailureState(message: 'gagal'),
        ),
        false,
      );
    });
  });
}

/// `Authenticated` butuh `User` non-null; nilai ini hanya dipakai sebagai
/// pembanding tipe, tidak pernah dibaca isinya.
const _unauthPlaceholder = User(
  id: 'placeholder',
  firebaseUid: 'placeholder',
  name: 'placeholder',
  email: 'placeholder@contoh.com',
);
