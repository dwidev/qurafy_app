import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../bloc/focus_lock_bloc.dart';
import '../bloc/focus_lock_event.dart';

/// Menyegarkan status kunci aplikasi setiap aplikasi kembali ke depan.
///
/// Izin Android hanya bisa diubah user di Pengaturan sistem, jadi satu-satunya
/// saat statusnya bisa berubah tanpa aksi di dalam Qurafy adalah ketika user
/// kembali dari layar itu. Tanpa penyegaran di sini, kartu status terus
/// menampilkan "Izinkan" walau izinnya sudah diberikan.
///
/// Yang dikirim `FocusLockLoadRequested`, bukan rekonsiliasi: pembacaan ini
/// tidak boleh melepas shield yang sedang dipakai sesi baca (rekonsiliasi
/// dengan `hasActiveSession: false` akan melakukannya).
class FocusLockStatusRefresh extends StatefulWidget {
  final Widget child;

  const FocusLockStatusRefresh({super.key, required this.child});

  @override
  State<FocusLockStatusRefresh> createState() => _FocusLockStatusRefreshState();
}

class _FocusLockStatusRefreshState extends State<FocusLockStatusRefresh>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;

    context.read<FocusLockBloc>().add(const FocusLockLoadRequested());
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
