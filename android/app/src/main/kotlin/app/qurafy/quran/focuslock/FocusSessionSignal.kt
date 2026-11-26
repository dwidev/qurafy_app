package app.qurafy.quran.focuslock

import android.app.Activity
import android.app.Application
import android.app.KeyguardManager
import android.content.Context
import android.media.AudioManager
import android.os.Bundle
import android.os.PowerManager
import app.qurafy.quran.MainActivity

/**
 * Sumber sinyal sesi baca (roadmap §3B). Tidak butuh izin apa pun: seluruhnya
 * dari siklus hidup Activity dan sinyal sistem yang bisa dibaca bebas.
 *
 * Aturannya satu baris: penjagaan menyala kalau `onUserLeaveHint` sudah menyala
 * **dan** Activity Qurafy sedang stopped. Konjungsinya yang penting, bukan
 * salah satunya:
 *
 * - `onActivityStopped` saja salah: sinyal itu juga menyala saat panggilan
 *   masuk, saat layar dimatikan, dan saat dialog sistem menutupi Qurafy.
 * - `onUserLeaveHint` saja juga salah: sinyal itu menyala **sebelum** Activity
 *   benar-benar berhenti, jadi overlay dipasang saat Qurafy masih terlihat.
 *
 * Karena deteksi berbasis siklus hidup, "Qurafy sedang di depan" dan "bukan
 * Qurafy" adalah satu-satunya yang bisa dibedakan — tidak ada aplikasi
 * terdepan yang bisa dibaca tanpa Usage Access (§2 batasan 7). Itu definisi
 * mode blanket, dan sebabnya overlay tidak pernah menyebut nama aplikasi.
 *
 * Pengecualian diambil dari keadaan sistem, bukan dari daftar package:
 * panggilan, layar mati, dan layar terkunci menahan overlay. Daftar itu dibaca
 * ulang tiap detik oleh `FocusGuardService` selama overlay memang diinginkan,
 * karena mode panggilan tidak punya callback di bawah API 31.
 */
object FocusSessionSignal : Application.ActivityLifecycleCallbacks {
  /** `onUserLeaveHint` sudah menyala: user pergi atas kemauannya sendiri. */
  @Volatile
  private var userLeftApp = false

  /** Activity Qurafy sedang stopped. */
  @Volatile
  private var hostStopped = false

  private var registered = false

  fun register(application: Application) {
    if (registered) return

    registered = true
    application.registerActivityLifecycleCallbacks(this)
  }

  /** Dipanggil `MainActivity.onUserLeaveHint`. */
  fun onUserLeaveHint() {
    userLeftApp = true
    publish()
  }

  /**
   * Benar kalau overlay harus ditahan meski user sudah meninggalkan Qurafy.
   * Dibaca `FocusGuardService` sebelum memasang overlay.
   */
  fun isGuardSuppressed(context: Context): Boolean =
    isCallActive(context) || !isScreenInteractive(context) || isKeyguardLocked(context)

  /**
   * Lupa seluruh sinyal yang tersisa. Dipanggil saat sesi baca berakhir: tanpa
   * ini `userLeftApp` yang masih menyala bisa memasang overlay di sesi
   * berikutnya sebelum user sempat keluar.
   */
  fun reset() {
    userLeftApp = false
    hostStopped = false
    publish()
  }

  override fun onActivityStopped(activity: Activity) {
    if (activity !is MainActivity) return

    hostStopped = true
    publish()
  }

  override fun onActivityResumed(activity: Activity) {
    if (activity !is MainActivity) return

    // Qurafy kembali di depan: penjagaan tidak lagi punya alasan, dan sinyal
    // keberangkatannya ikut dilupakan supaya tidak menyalakan overlay di sesi
    // berikutnya.
    hostStopped = false
    userLeftApp = false
    publish()
  }

  override fun onActivityCreated(activity: Activity, savedInstanceState: Bundle?) = Unit

  override fun onActivityStarted(activity: Activity) = Unit

  override fun onActivityPaused(activity: Activity) = Unit

  override fun onActivitySaveInstanceState(activity: Activity, outState: Bundle) = Unit

  override fun onActivityDestroyed(activity: Activity) = Unit

  private fun publish() {
    // Perintah ini hanya berguna kalau penjaganya memang hidup; `FocusGuardService`
    // sendiri yang memutuskan, karena hanya dia yang tahu ada sesi atau tidak.
    // Sinyal siklus hidup menyala di luar sesi juga, dan di situ tidak boleh ada
    // notifikasi yang muncul.
    if (userLeftApp && hostStopped) {
      FocusGuardService.requestOverlay()
    } else {
      FocusGuardService.requestHide()
    }
  }

  /**
   * Mode audio yang menandakan panggilan. `MODE_RINGTONE` menangkap panggilan
   * yang sedang berdering, dua sisanya panggilan yang sudah terjawab.
   *
   * Dipilih daripada `TelephonyCallback` karena tidak butuh `READ_PHONE_STATE`
   * — izin runtime dengan dialog, dan dialog itu justru jenis gangguan yang
   * ingin dihindari (§0).
   */
  private fun isCallActive(context: Context): Boolean {
    val audio = context.getSystemService(Context.AUDIO_SERVICE) as? AudioManager
      ?: return false

    return when (audio.mode) {
      AudioManager.MODE_RINGTONE,
      AudioManager.MODE_IN_CALL,
      AudioManager.MODE_IN_COMMUNICATION,
      -> true
      else -> false
    }
  }

  private fun isScreenInteractive(context: Context): Boolean {
    val power = context.getSystemService(Context.POWER_SERVICE) as? PowerManager
      ?: return true

    return power.isInteractive
  }

  private fun isKeyguardLocked(context: Context): Boolean {
    val keyguard = context.getSystemService(Context.KEYGUARD_SERVICE) as? KeyguardManager
      ?: return false

    return keyguard.isKeyguardLocked
  }
}
