package id.qurafy.app.focuslock

import android.content.ActivityNotFoundException
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import android.util.Log
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

private const val CHANNEL_NAME = "com.qurafy.app/focus_lock"
private const val TAG = "FocusLockChannel"

/**
 * Jembatan MethodChannel `com.qurafy.app/focus_lock` sisi Android.
 *
 * Nama channel dan nama method sama dengan sisi iOS supaya `FocusLockService`
 * tetap satu pintu. Yang berbeda hanya bentuk argumen (`packages`, bukan
 * `selectionBlob`) dan dua method khusus Android untuk membuka Pengaturan.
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
      "pickApps" -> result.error(
        "PICKER_UNAVAILABLE",
        "Pemilihan aplikasi di Android dilakukan di layar Qurafy.",
        null,
      )
      "listInstalledApps" -> listInstalledApps(appContext, result)
      "applyShield" -> applyShield(appContext, call, result)
      "clearShield" -> clearShield(appContext, result)
      "getStatus" -> result.success(FocusLockManager.status(appContext))
      "openUsageAccessSettings" -> openSettings(
        appContext,
        Intent(Settings.ACTION_USAGE_ACCESS_SETTINGS),
        result,
      )
      "openOverlaySettings" -> openSettings(
        appContext,
        Intent(
          Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
          Uri.parse("package:${appContext.packageName}"),
        ),
        result,
      )
      else -> result.notImplemented()
    }
  }
}

/**
 * Membaca 100+ ikon lalu meng-encode PNG-nya tidak dikerjakan di main thread:
 * itu membuat layar pemilihan tersendat tepat saat dibuka.
 */
private fun listInstalledApps(context: Context, result: MethodChannel.Result) {
  Thread {
    val apps = try {
      InstalledAppsReader.read(context)
    } catch (error: Exception) {
      postOnMain {
        result.error(
          "APP_LIST_UNAVAILABLE",
          "Daftar aplikasi tidak bisa dibaca di perangkat ini.",
          error.message,
        )
      }
      return@Thread
    }

    postOnMain { result.success(apps) }
  }.start()
}

private fun applyShield(
  context: Context,
  call: MethodCall,
  result: MethodChannel.Result,
) {
  val packages = call.argument<List<String>>("packages")
  val isValid = packages != null &&
    packages.isNotEmpty() &&
    packages.all { !it.isNullOrBlank() }
  if (!isValid) {
    result.error(
      "INVALID_SELECTION",
      "Pilih minimal satu aplikasi untuk dikunci.",
      null,
    )
    return
  }

  when (FocusLockManager.authStatus(context)) {
    FocusLockManager.UNSUPPORTED -> result.error(
      "UNSUPPORTED_OS",
      "Kunci aplikasi lain butuh Android 8 ke atas.",
      null,
    )
    FocusLockManager.APPROVED -> {
      val applied = FocusLockManager.applyShield(context, packages)
      if (applied && startGuard(context)) {
        result.success(true)
      } else {
        // Daftar kunci yang tersimpan tanpa penjaga yang hidup akan dilaporkan
        // `getStatus` sebagai shield aktif padahal tidak ada yang menjaga.
        // Bersihkan lagi supaya state tidak berbohong.
        Log.w(TAG, "Shield batal dipasang: applied=$applied, penjaga gagal menyala.")
        FocusLockManager.clearShield(context)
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
 * Menyalakan penjaga. Kartu `applyShield` di roadmap §4 memang satu langkah:
 * memasang kunci sekaligus menyalakan penjaganya, karena daftar kunci tanpa
 * penjaga tidak menjaga apa pun.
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
 * layar, baru hapus daftarnya.
 */
private fun clearShield(context: Context, result: MethodChannel.Result) {
  FocusGuardService.stop(context)
  FocusOverlay.hide()
  result.success(FocusLockManager.clearShield(context))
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

private fun postOnMain(block: () -> Unit) {
  Handler(Looper.getMainLooper()).post(block)
}
