import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/qf_snack_bar.dart';
import '../bloc/focus_lock_bloc.dart';
import '../bloc/focus_lock_state.dart';

/// Pesan kegagalan kunci aplikasi dalam bahasa aktif.
String _failureMessage(BuildContext context, FocusLockFailure failure) {
  final l10n = context.l10n;
  return switch (failure.code) {
    'PICKER_UNAVAILABLE' => l10n.focusErrorPickerUnavailable,
    'UNSUPPORTED_OS' => l10n.focusErrorUnsupportedOs,
    'EMPTY_SELECTION' => l10n.focusErrorEmptySelection,
    'APPLY_FAILED' => l10n.focusErrorApplyFailed,
    _ => l10n.focusErrorGeneric,
  };
}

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
              previous.code != current.code ||
              previous.message != current.message),
      listener: (context, state) {
        if (state is! FocusLockFailure) return;

        // Kegagalan shield ditampilkan lewat toast mengambang agar terlihat
        // meski dipasang di akar aplikasi.
        QfSnackBar.error(context, _failureMessage(context, state));
      },
      child: child,
    );
  }
}
