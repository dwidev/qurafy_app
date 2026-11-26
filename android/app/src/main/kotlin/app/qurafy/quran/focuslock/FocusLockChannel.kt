package app.qurafy.quran.focuslock

import android.content.ActivityNotFoundException
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.provider.Settings
import android.util.Log
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel

private const val CHANNEL_NAME = "app.qurafy.quran/focus_lock"
private const val TAG = "FocusLockChannel"

/**
 * Jembatan MethodChannel `app.qurafy.quran/focus_lock` sisi Android.
 *
 * Nama channel dan nama method sama dengan sisi iOS supaya `FocusLockService`
 * tetap satu pintu. Yang berbeda: Android tidak punya daftar aplikasi, jadi
 * `applyShield` di sini tidak menerima argumen apa pun, dan `pickApps` tidak
 * dilayani karena pemilihan aplikasi tidak ada di platform ini.
 *
 * Context yang dipakai adalah application context, bukan Activity: mengirim
 * user ke Pengaturan lewat `FLAG_ACTIVITY_NEW_TASK` tidak butuh Activity, dan
 * menahan Activity di dalam handler channel berisiko bocor saat Activity
 * dibuat ulang.
 */
fun setupFocusLockChannel(messenger: BinaryMessenger, context: Context) {
  val appContext = context.applicationContext

  MethodChannel(messenger, CHANNEL_NAME).setMethodCallHandler { call, result ->
    when (call.method) {
      "requestAuthorization" -> result.success(FocusLockManager.authStatus(appContext))
      "applyShield" -> applyShield(appContext, result)
      "clearShield" -> clearShield(appContext, result)
      "getStatus" -> result.success(FocusLockManager.status(appContext))
      "openOverlaySettings" -> openSettings(
        appContext,
        Intent(
          Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
          Uri.parse("package:${appContext.packageName}"),
        ),
        result,
      )
      "openDndSettings" -> openSettings(
        appContext,
        Intent(Settings.ACTION_NOTIFICATION_POLICY_ACCESS_SETTINGS),
        result,
      )
      else -> result.notImplemented()
    }
  }
}

/**
 * Memasang kunci menyeluruh: menyalakan penjaga, yang lalu menggambar overlay
 * saat Qurafy tidak lagi di depan.
 *
 * `applyShield` di Android adalah satu langkah, bukan dua (roadmap §4 butir 3):
 * tidak ada yang perlu disimpan lebih dulu, jadi tidak ada jalur di mana kunci
 * tercatat tapi penjaganya tidak menyala.
 */
private fun applyShield(context: Context, result: MethodChannel.Result) {
  when (FocusLockManager.authStatus(context)) {
    FocusLockManager.UNSUPPORTED -> result.error(
      "UNSUPPORTED_OS",
      "Kunci aplikasi lain butuh Android 8 ke atas.",
      null,
    )
    FocusLockManager.APPROVED -> {
      if (startGuard(context)) {
        // DND ikut menyala bersama penjaganya (roadmap §4 butir 3). Hasilnya
        // sengaja tidak menggagalkan pemasangan: DND tidak pernah memblokir sesi
        // (D-AD-7), dan izinnya belum tentu ada. Yang tahu keadaan sebenarnya
        // adalah baris DND di kartu status, yang membaca `getStatus`.
        FocusDndController.enable(context)
        result.success(true)
      } else {
        result.error(
          "INVALID_SELECTION",
          "Penjaga fokus gagal dinyalakan, coba lagi.",
          null,
        )
      }
    }
    else -> {
      // Penolakan izin adalah kejadian normal, bukan crash, jadi jejaknya
      // ditaruh di logcat. Tanpa ini satu-satunya petunjuk kegagalan adalah
      // pesan di layar, dan layar sesi tidak menampilkannya.
      val missing = FocusLockManager.missingPermissions(context)
      Log.w(TAG, "Shield ditolak, izin belum aktif: ${missing.joinToString()}")
      result.error(
        "AUTH_DENIED",
        "${missing.joinToString(" dan ")} belum aktif. Aktifkan dulu di Pengaturan Android.",
        null,
      )
    }
  }
}

/**
 * Menyalakan penjaga.
 *
 * API 31 ke atas melarang memulai foreground service dari latar belakang.
 * Pemanggilnya selalu Qurafy yang sedang di depan layar, jadi pelanggaran itu
 * berarti ada yang tidak beres dan pemanggilnya perlu tahu lewat `false`.
 *
 * Yang diperiksa di sini hanya keberhasilan perintah menyalakannya. Service-nya
 * sendiri menandai dirinya hidup di `onStartCommand`, dan keadaan itu baru
 * terbaca lewat `getStatus` setelah putaran main thread berikutnya.
 */
private fun startGuard(context: Context): Boolean = try {
  FocusGuardService.start(context)
  true
} catch (error: Exception) {
  Log.w(TAG, "Penjaga fokus gagal dinyalakan.", error)
  false
}

/**
 * Melepas kunci: matikan penjaganya dulu supaya overlay tidak tertinggal di
 * layar, lalu lupakan sinyal sesi yang tersisa.
 *
 * DND dimatikan di sini, bukan di `onDestroy` service, karena hanya jalur ini
 * yang tahu sesinya memang selesai. Kalau rule-nya tertinggal menyala, ponsel
 * user tetap senyap tanpa apa pun di layar yang menjelaskan kenapa — dan itu
 * kegagalan yang tidak boleh dibiarkan (roadmap §3D).
 */
private fun clearShield(context: Context, result: MethodChannel.Result) {
  FocusGuardService.stop(context)
  FocusOverlay.hide()
  FocusSessionSignal.reset()
  FocusDndController.disable(context)
  result.success(true)
}

private fun openSettings(
  context: Context,
  intent: Intent,
  result: MethodChannel.Result,
) {
  intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)

  try {
    context.startActivity(intent)
    result.success(null)
  } catch (error: ActivityNotFoundException) {
    result.error(
      "SETTINGS_UNAVAILABLE",
      "Layar Pengaturan tidak bisa dibuka di perangkat ini.",
      error.message,
    )
  }
}
