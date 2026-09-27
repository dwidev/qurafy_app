import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../bloc/focus_lock_bloc.dart';
import '../bloc/focus_lock_state.dart';

/// Menampilkan kegagalan kunci aplikasi sebagai pesan yang terlihat user.
///
/// Kegagalan shield hampir selalu terjadi di luar layar yang memicunya: sesi
/// minta kunci dipasang, native menolak karena izin belum lengkap, dan layar
/// sesi tidak punya tempat untuk pesan itu. Tanpa widget ini penolakan tersebut
/// tidak terlihat sama sekali — sesi tetap berjalan, hanya tanpa penjaga.
///
/// Widget dipasang sekali di akar aplikasi (`main.dart`) karena `FocusLockBloc`
/// juga satu instance di sana. Kalau pemasangan ditaruh di layar sesi, dua
/// layar yang hidup bersamaan akan menampilkan pesan yang sama dua kali.
///
/// Widget ini tidak memanggil usecase maupun service apa pun; ia hanya
/// mendengarkan state, sesuai aturan layer di AGENTS.md.
class FocusLockFailureListener extends StatelessWidget {
  const FocusLockFailureListener({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return BlocListener<FocusLockBloc, FocusLockState>(
      // Pesan yang sama beruntun hanya ditampilkan sekali: beberapa event
      // sekaligus (misalnya pasang lalu lepas) bisa gagal dengan sebab yang
      // sama, dan dua snackbar kembar terbaca seperti dua masalah berbeda.
      listenWhen: (previous, current) =>
          current is FocusLockFailure &&
          (previous is! FocusLockFailure ||
              previous.message != current.message),
      listener: (context, state) {
        if (state is! FocusLockFailure) return;

        // Di akar aplikasi messenger bisa belum ada (misalnya saat splash
        // belum punya Scaffold). Pesannya dilewatkan, bukan dipaksa tampil di
        // layar yang salah.
        final messenger = ScaffoldMessenger.maybeOf(context);
        messenger
          ?..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(state.message)));
      },
      child: child,
    );
  }
}
