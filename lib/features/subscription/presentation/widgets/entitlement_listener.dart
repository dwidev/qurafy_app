import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_state.dart';
import '../../../../core/localization/locale_cubit.dart';
import '../cubit/entitlement_cubit.dart';

/// Kapan listener perlu bereaksi terhadap perubahan state auth.
///
/// Hanya dua keadaan yang penting: pengguna masuk ([Authenticated]) dan
/// pengguna keluar ([Unauthenticated]).
///
/// Sengaja **tidak** memeriksa pasangan `prev`/`curr` seperti
/// `prev is Authenticated && curr is Unauthenticated`. `AuthBloc` melewati
/// [AuthLoading] saat logout, sehingga ketika `curr` menjadi
/// `Unauthenticated`, `prev` sudah `AuthLoading` — pasangan itu tidak pernah
/// cocok dan logout terlewat sepenuhnya, meninggalkan status Pro milik akun
/// sebelumnya tetap terpakai oleh akun berikutnya.
bool shouldReactToAuthChange(AuthState previous, AuthState current) =>
    current is Authenticated || current is Unauthenticated;

/// Mengelola lifecycle entitlement dari layar pertama setelah login.
///
/// Ditempel di `HomePage` (bukan di `main`) karena entitlement hanya relevan
/// setelah user masuk — sama seperti `SettingsBloc`/`PrayerTimeBloc` yang juga
/// dibaca pertama kali dari HomePage. Splash tetap memulainya lebih dulu
/// (`EntitlementCubit.start`) supaya dashboard pertama sudah benar.
///
/// Tanggung jawab:
/// 1. initState: siapkan entitlement saat layar pertama setelah login.
/// 2. Lifecycle resumed: periksa ulang ke server **hanya bila** cache sudah
///    basi atau sudah lewat [EntitlementCubit.resumeRefreshInterval], supaya
///    perpindahan aplikasi tidak menjadi request berulang.
/// 3. Auth listener: login sukses → start, logout/unauth → hapus cache
///    pengguna lalu kembali ke state awal.
///
/// Catatan: 422 Pro sentinels ditangani per-feature BLoC (pola
/// `KhatamArchiveBloc.shareProRequired`), UI memakai `BlocListener` untuk
/// memunculkan `QfPaywallBottomSheet`.
class EntitlementListener extends StatefulWidget {
  final Widget child;

  const EntitlementListener({super.key, required this.child});

  @override
  State<EntitlementListener> createState() => _EntitlementListenerState();
}

class _EntitlementListenerState extends State<EntitlementListener>
    with WidgetsBindingObserver {
  /// Menjaga refresh tidak menumpuk saat event `resumed` datang beruntun.
  bool _refreshing = false;

  /// `Unauthenticated` bisa muncul sesaat saat cek sesi gagal (mis. jaringan),
  /// bukan berarti pengguna logout. Penghapusan entitlement ditunda sebentar
  /// dan dibatalkan bila sesi ternyata kembali login, supaya status Pro tidak
  /// sempat jatuh ke Gratis.
  Timer? _clearTimer;
  static const Duration _clearDelay = Duration(seconds: 2);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (context.read<AuthBloc>().state is Authenticated) {
      _start();
    }
  }

  @override
  void dispose() {
    _clearTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _scheduleClear() {
    _clearTimer?.cancel();
    _clearTimer = Timer(_clearDelay, () {
      if (!mounted) return;
      if (context.read<AuthBloc>().state is Unauthenticated) {
        context.read<EntitlementCubit>().clear();
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    _refreshIfStale();
  }

  /// Mulai dari cache; server hanya dipanggil bila cache belum ada atau basi.
  void _start() {
    if (_refreshing || !mounted) return;
    _refreshing = true;
    context
        .read<EntitlementCubit>()
        .start(language: context.read<LocaleCubit>().state.code)
        .whenComplete(() {
          _refreshing = false;
        });
  }

  void _refreshIfStale() {
    if (_refreshing || !mounted) return;
    if (context.read<AuthBloc>().state is! Authenticated) return;
    _refreshing = true;
    context
        .read<EntitlementCubit>()
        .refreshIfStale(language: context.read<LocaleCubit>().state.code)
        .whenComplete(() {
          _refreshing = false;
        });
  }

  /// Mendengarkan transisi auth: login memulai [EntitlementCubit], logout
  /// mengosongkan state-nya secepatnya supaya tidak ada jendela di mana widget
  /// masih membaca tier akun sebelumnya.
  ///
  /// Pembersihan cache saat logout juga dipasang di `LogoutUseCase`, karena di
  /// sini profil pengguna bisa saja sudah terhapus sehingga `userId` pemilik
  /// cache tidak lagi terbaca. Keduanya saling menutupi, bukan duplikasi.
  ///
  /// Pemilihan state ada di [shouldReactToAuthChange] supaya bisa diuji tanpa
  /// membangun widget.
  @override
  Widget build(BuildContext context) {
    return BlocListener<AuthBloc, AuthState>(
      listenWhen: shouldReactToAuthChange,
      listener: (context, state) {
        if (state is Authenticated) {
          _clearTimer?.cancel();
          _start();
        } else if (state is Unauthenticated) {
          _scheduleClear();
        }
      },
      child: widget.child,
    );
  }
}
