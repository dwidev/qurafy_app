import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/monitoring/alice_service.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_state.dart';
import '../../domain/usecases/acknowledge_entitlement_trophies_use_case.dart';
import '../cubit/entitlement_cubit.dart';
import '../cubit/entitlement_state.dart';
import '../entitlement_trophy_presenter.dart';

/// Menampilkan lencana Pro yang baru terbuka dari response entitlement live.
///
/// Dipasang di akar aplikasi karena fetch entitlement bisa terjadi di mana pun
/// (login, resume, push, pembelian) dan overlay tidak boleh bergantung pada
/// halaman paket sedang terbuka. Cache ([EntitlementFromCache]/[EntitlementStale])
/// tidak pernah membawa kode, jadi ack yang diikuti paint cache tidak
/// memunculkan ulang lencana.
class EntitlementTrophyListener extends StatefulWidget {
  final Widget child;

  const EntitlementTrophyListener({super.key, required this.child});

  @override
  State<EntitlementTrophyListener> createState() =>
      _EntitlementTrophyListenerState();
}

class _EntitlementTrophyListenerState extends State<EntitlementTrophyListener> {
  late final AcknowledgeEntitlementTrophiesUseCase _acknowledgeUseCase;
  StreamSubscription<List<String>>? _codesSubscription;
  Object? _watchedCubit;

  @override
  void initState() {
    super.initState();
    _acknowledgeUseCase = getIt<AcknowledgeEntitlementTrophiesUseCase>();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final cubit = context.read<EntitlementCubit>();
    if (identical(_watchedCubit, cubit)) return;
    _watchedCubit = cubit;
    _codesSubscription?.cancel();
    // Kode dari jalur verify dikirim lewat stream ini, di luar state
    // entitlement, supaya cache/stale tidak naik derajat menjadi Loaded.
    _codesSubscription = cubit.newlyUnlockedCodes.listen(
      (codes) => unawaited(_presentCodes(codes)),
    );
  }

  @override
  void dispose() {
    _codesSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<EntitlementCubit, EntitlementState>(
      listenWhen: (previous, current) =>
          current.newlyUnlockedOrEmpty.isNotEmpty,
      listener: (context, state) => unawaited(_present(state)),
      child: widget.child,
    );
  }

  Future<void> _present(EntitlementState state) async {
    if (!mounted) return;
    await handleEntitlementTrophyState(
      isAuthenticated: context.read<AuthBloc>().state is Authenticated,
      state: state,
      present: _presentWithOverlay,
      acknowledge: _acknowledge,
    );
  }

  Future<void> _presentCodes(List<String> codes) async {
    if (!mounted) return;
    final cubit = context.read<EntitlementCubit>();
    await handleEntitlementTrophyCodes(
      isAuthenticated: context.read<AuthBloc>().state is Authenticated,
      codes: codes,
      present: _presentWithOverlay,
      acknowledge: _acknowledge,
    );
    // Pembelian yang menunggu (`publishNewlyUnlockedAndWait`) baru boleh
    // lanjut setelah overlay selesai; ack sudah dikirim di dalam handler.
    cubit.completeNewlyUnlockedPresentation();
  }

  Future<bool> _presentWithOverlay(List<String> codes) async {
    // Context di akar aplikasi berada di atas Navigator, jadi overlay harus
    // dipasang lewat context milik Navigator itu sendiri.
    final overlayContext = navigatorKey.currentState?.overlay?.context;
    if (overlayContext == null) return false;
    return EntitlementTrophyPresenter.present(overlayContext, codes);
  }

  /// Ack bersifat fire-and-forget: kegagalan cukup dicatat, kode tetap
  /// menunggu di server dan dicoba lagi pada fetch berikutnya.
  Future<void> _acknowledge(List<String> codes) =>
      acknowledgeTrophiesSafely(_acknowledgeUseCase, codes);
}

/// Menjalankan ack dengan semua kegagalan ditelan.
///
/// Kegagalan apa pun (jaringan, 401, bug) tidak boleh memunculkan snackbar,
/// mengubah state, atau menandai kode sudah tampil di klien. Server tetap
/// memegang antreannya untuk fetch berikutnya.
@visibleForTesting
Future<void> acknowledgeTrophiesSafely(
  AcknowledgeEntitlementTrophiesUseCase useCase,
  List<String> codes,
) async {
  try {
    final result = await useCase(AcknowledgeEntitlementTrophiesParams(codes));
    result.fold(
      (failure) =>
          debugPrint('[entitlement] ack trophies gagal: ${failure.code}'),
      (_) {},
    );
  } catch (error) {
    debugPrint('[entitlement] ack trophies gagal: $error');
  }
}

/// Keputusan tampil/ack dipisah dari widget agar bisa diuji tanpa dialog.
///
/// Hanya state live yang membawa kode ([EntitlementState.newlyUnlockedOrEmpty]),
/// hanya pengguna login yang boleh melihat overlay, dan ack hanya dikirim
/// setelah carousel benar-benar tampil lalu ditutup. Bila presenter melewati
/// (overlay lain sedang tampil / sudah tampil sesi ini), kode dibiarkan
/// menunggu di server.
@visibleForTesting
Future<void> handleEntitlementTrophyState({
  required bool isAuthenticated,
  required EntitlementState state,
  required Future<bool> Function(List<String> codes) present,
  required Future<void> Function(List<String> codes) acknowledge,
}) async {
  await handleEntitlementTrophyCodes(
    isAuthenticated: isAuthenticated,
    codes: state.newlyUnlockedOrEmpty,
    present: present,
    acknowledge: acknowledge,
  );
}

/// Varian berbasis daftar kode, dipakai jalur verify (stream cubit).
@visibleForTesting
Future<void> handleEntitlementTrophyCodes({
  required bool isAuthenticated,
  required List<String> codes,
  required Future<bool> Function(List<String> codes) present,
  required Future<void> Function(List<String> codes) acknowledge,
}) async {
  if (!isAuthenticated) return;
  if (codes.isEmpty) return;

  final shown = await present(codes);
  if (!shown) return;

  await acknowledge(codes);
}
