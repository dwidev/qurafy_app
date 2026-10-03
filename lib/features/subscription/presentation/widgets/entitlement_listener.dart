import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_state.dart';
import '../cubit/entitlement_cubit.dart';

/// Mengelola lifecycle entitlement dari layar pertama setelah login.
///
/// Ditempel di `HomePage` (bukan di `main`) karena entitlement hanya relevan
/// setelah user masuk — sama seperti `SettingsBloc`/`PrayerTimeBloc` yang juga
/// dibaca pertama kali dari HomePage.
///
/// Tanggung jawab:
/// 1. initState: baca entitlement saat layar pertama setelah login.
/// 2. Lifecycle resumed: refresh saat user kembali ke app (misal baru bayar Pro
///    di store lalu kembali).
/// 3. Auth listener: login sukses → refresh, logout/unauth → reset ke Free.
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

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    _refresh();
  }

  void _refresh() {
    if (_refreshing || !mounted) return;
    final authState = context.read<AuthBloc>().state;
    if (authState is! Authenticated) return;
    _refreshing = true;
    context.read<EntitlementCubit>().refresh().whenComplete(() {
      _refreshing = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<AuthBloc, AuthState>(
      listenWhen: (prev, curr) =>
          curr is Authenticated ||
          (prev is Authenticated && curr is Unauthenticated),
      listener: (context, state) {
        if (state is Authenticated) {
          context.read<EntitlementCubit>().refresh();
        } else {
          context.read<EntitlementCubit>().reset();
        }
      },
      child: widget.child,
    );
  }
}
