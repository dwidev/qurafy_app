package id.qurafy.app

import android.os.Bundle
import id.qurafy.app.focuslock.FocusLockManager
import id.qurafy.app.focuslock.FocusSessionSignal
import id.qurafy.app.focuslock.setupFocusLockChannel
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : FlutterActivity() {
  override fun onCreate(savedInstanceState: Bundle?) {
    super.onCreate(savedInstanceState)

    // Dua sinyal deteksi kunci aplikasi tinggal di sini, bukan di service:
    // hanya Activity yang tahu kapan user meninggalkannya (roadmap §3B).
    FocusSessionSignal.register(application)

    // Sesi baca hidup selama Activity hidup. Penjaga fokus membaca sinyal ini
    // untuk tahu kapan penjagaan tidak lagi punya alasan untuk berjalan
    // (D-AD-5): Activity mati berarti sesi selesai.
    FocusLockManager.setHostAlive(true)
  }

  override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
    super.configureFlutterEngine(flutterEngine)

    setupFocusLockChannel(flutterEngine.dartExecutor.binaryMessenger, applicationContext)
  }

  /**
   * Dipanggil sistem saat user meninggalkan Activity atas kemauannya sendiri:
   * Home, Recents, atau membuka aplikasi lain. Dokumentasi Android menyatakan
   * eksplisit bahwa sinyal ini **tidak** menyala saat panggilan masuk membawa
   * Activity in-call ke depan — persis pembedaan yang dibutuhkan penjaga.
   *
   * `super` wajib dipanggil: tanpa itu perilaku bawaan `FlutterActivity` ikut
   * rusak.
   */
  override fun onUserLeaveHint() {
    super.onUserLeaveHint()

    FocusSessionSignal.onUserLeaveHint()
  }

  override fun onDestroy() {
    FocusLockManager.setHostAlive(false)
    super.onDestroy()
  }
}
