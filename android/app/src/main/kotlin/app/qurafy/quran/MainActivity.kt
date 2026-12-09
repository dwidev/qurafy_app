package app.qurafy.quran

import android.content.Intent
import android.os.Bundle
import android.provider.Settings
import com.ryanheise.audioservice.AudioServiceActivity
import app.qurafy.quran.focuslock.FocusDndController
import app.qurafy.quran.focuslock.FocusLockManager
import app.qurafy.quran.focuslock.FocusSessionSignal
import app.qurafy.quran.focuslock.setupFocusLockChannel
import app.qurafy.quran.liveactivity.setupLiveActivityChannel
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : AudioServiceActivity() {
  override fun onCreate(savedInstanceState: Bundle?) {
    super.onCreate(savedInstanceState)

    // Dua sinyal deteksi kunci aplikasi tinggal di sini, bukan di service:
    // hanya Activity yang tahu kapan user meninggalkannya (roadmap §3B).
    FocusSessionSignal.register(application)

    // Sesi baca hidup selama Activity hidup. Penjaga fokus membaca sinyal ini
    // untuk tahu kapan penjagaan tidak lagi punya alasan untuk berjalan
    // (D-AD-5): Activity mati berarti sesi selesai.
    FocusLockManager.setHostAlive(true)

    // Rekonsiliasi cold start untuk DND. Aturan Jangan Ganggu hidup di sistem
    // dan bertahan melewati force-quit, jadi aplikasi yang dibuka kembali bisa
    // menemukan rule menyala tanpa sesi hidup — dan tidak ada callback yang
    // bisa membereskannya saat prosesnya sudah mati (roadmap §3D butir 4).
    //
    // `isGuardRunning` dipakai sebagai penanda sesi: penjaga hidup selama sesi
    // baca berlangsung, dan flag itu memang hilang bersama prosesnya.
    FocusDndController.reconcile(
      applicationContext,
      hasActiveSession = FocusLockManager.isGuardRunning(),
    )
  }

  override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
    super.configureFlutterEngine(flutterEngine)

    setupFocusLockChannel(flutterEngine.dartExecutor.binaryMessenger, applicationContext)

    // Live Activity Android: notifikasi timer yang bertahan di lock screen
    // selama sesi baca. Padanannya di iOS adalah ActivityKit, dan channel-nya
    // sengaja memakai nama yang sama supaya `LiveActivityService` di Dart
    // tetap satu pintu.
    setupLiveActivityChannel(flutterEngine.dartExecutor.binaryMessenger, applicationContext)

    // Langsung ke layar notifikasi aplikasi (bukan app details umum), supaya
    // pengguna tinggal menyalakan toggle izin notifikasi.
    MethodChannel(
      flutterEngine.dartExecutor.binaryMessenger,
      "app.qurafy.quran/notification_settings",
    ).setMethodCallHandler { call, result ->
      if (call.method != "openNotificationSettings") {
        result.notImplemented()
        return@setMethodCallHandler
      }
      try {
        val intent = Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS).apply {
          putExtra(Settings.EXTRA_APP_PACKAGE, packageName)
          addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        }
        startActivity(intent)
        result.success(null)
      } catch (error: Exception) {
        result.error("UNAVAILABLE", error.message, null)
      }
    }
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
