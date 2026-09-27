package id.qurafy.app

import android.os.Bundle
import id.qurafy.app.focuslock.FocusLockManager
import id.qurafy.app.focuslock.setupFocusLockChannel
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : FlutterActivity() {
  override fun onCreate(savedInstanceState: Bundle?) {
    super.onCreate(savedInstanceState)

    // Sesi baca hidup selama Activity hidup. Penjaga fokus membaca sinyal ini
    // untuk tahu kapan penjagaan tidak lagi punya alasan untuk berjalan
    // (D-AD-5): Activity mati berarti sesi selesai.
    FocusLockManager.setHostAlive(true)
  }

  override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
    super.configureFlutterEngine(flutterEngine)

    setupFocusLockChannel(flutterEngine.dartExecutor.binaryMessenger, applicationContext)
  }

  override fun onDestroy() {
    FocusLockManager.setHostAlive(false)
    super.onDestroy()
  }
}
