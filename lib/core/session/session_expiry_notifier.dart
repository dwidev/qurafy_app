import 'dart:async';

import 'package:injectable/injectable.dart';

/// Sinyal bahwa sesi berakhir tanpa aksi pengguna (refresh token ditolak atau
/// gagal), sehingga layar yang masih terbuka harus kembali ke halaman masuk.
///
/// Dipisah dari `AuthBloc` karena pemancarnya ada di lapisan jaringan, yang
/// tidak boleh tahu soal Bloc. Pendengar dipasang sekali di `main.dart`.
@lazySingleton
class SessionExpiryNotifier {
  final _controller = StreamController<void>.broadcast();

  /// Dipancarkan setiap kali token dibersihkan karena sesi tidak bisa
  /// dilanjutkan.
  Stream<void> get onExpired => _controller.stream;

  void notify() {
    if (!_controller.isClosed) _controller.add(null);
  }

  Future<void> dispose() => _controller.close();
}
