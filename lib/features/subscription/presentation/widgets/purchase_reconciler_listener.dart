import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_state.dart';
import '../cubit/entitlement_cubit.dart';
import '../cubit/entitlement_state.dart';
import '../purchase_reconciler.dart';
import 'entitlement_listener.dart';

/// Menjaga pembelian tetap diverifikasi selama sesi login.
///
/// Dipasang di akar aplikasi (`MaterialApp.builder`), bukan di halaman paket:
/// pembelian bisa selesai setelah paywall ditutup, dan server harus tetap
/// menerima buktinya sebelum Play me-refund setelah 3 hari.
class PurchaseReconcilerListener extends StatefulWidget {
  final Widget child;

  const PurchaseReconcilerListener({super.key, required this.child});

  @override
  State<PurchaseReconcilerListener> createState() =>
      _PurchaseReconcilerListenerState();
}

class _PurchaseReconcilerListenerState extends State<PurchaseReconcilerListener>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (context.read<AuthBloc>().state is Authenticated) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _start();
      });
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    unawaited(getIt<PurchaseReconciler>().onResume());
  }

  /// Login memulai reconciler; logout menghentikannya supaya pembelian akun
  /// sebelumnya tidak dikirim atas nama sesi berikutnya.
  @override
  Widget build(BuildContext context) {
    return BlocListener<AuthBloc, AuthState>(
      listenWhen: shouldReactToAuthChange,
      listener: (context, state) {
        if (state is Authenticated) {
          _start(context);
        } else if (state is Unauthenticated) {
          unawaited(getIt<PurchaseReconciler>().stop());
        }
      },
      child: widget.child,
    );
  }

  void _start([BuildContext? context]) {
    final effective = context ?? this.context;
    unawaited(
      getIt<PurchaseReconciler>().start(
        // Hasil verify sudah membawa entitlement terbaru; GET ulang hanya
        // menambah request tanpa informasi baru.
        applyEntitlement: (entitlement) async {
          if (!effective.mounted) return;
          await effective.read<EntitlementCubit>().applyVerifiedEntitlement(
            entitlement,
          );
        },
        onNewlyUnlocked: (codes) async {
          if (!effective.mounted) return;
          await effective.read<EntitlementCubit>().publishNewlyUnlockedAndWait(
            codes,
          );
        },
        // Restore hanya bila server menyatakan akun punya riwayat pembelian.
        // Entitlement yang belum termuat -> jangan restore (aman); pemicu
        // berikutnya (resume) akan mencoba lagi setelah status tersedia.
        shouldRestorePurchases: () {
          if (!effective.mounted) return false;
          final entitlement = effective
              .read<EntitlementCubit>()
              .state
              .entitlementOrNull;
          return entitlement?.hasPurchases ?? false;
        },
      ),
    );
  }
}
