package id.qurafy.app.focuslock

import android.app.AppOpsManager
import android.content.Context
import android.content.SharedPreferences
import android.os.Build
import android.os.Process
import android.provider.Settings

/**
 * Sumber kebenaran sisi Android untuk izin dan state kunci aplikasi.
 *
 * Android tidak punya dialog izin untuk fitur ini: `PACKAGE_USAGE_STATS` dan
 * `SYSTEM_ALERT_WINDOW` hanya bisa dinyalakan user di Pengaturan sistem. Karena
 * itu manager ini membaca izin, bukan memintanya.
 *
 * Pemetaan status ke `FocusLockAuthStatus` (D-AD-6): kedua izin ada =
 * `approved`, salah satu pernah diberikan lalu dicabut = `denied`, belum
 * pernah diberikan sama sekali = `notDetermined`, dan API di bawah 26 =
 * `unsupported`.
 */
object FocusLockManager {
  const val APPROVED = "approved"
  const val DENIED = "denied"
  const val NOT_DETERMINED = "notDetermined"
  const val UNSUPPORTED = "unsupported"

  /** API 26 versi terendah yang punya `TYPE_APPLICATION_OVERLAY`. */
  private const val MIN_SUPPORTED_SDK = Build.VERSION_CODES.O

  /** Sebutan izin di pesan penolakan, sama dengan label di Pengaturan Android. */
  const val ACCESS_USAGE_LABEL = "Akses pakai"
  const val OVERLAY_LABEL = "Tampil di atas aplikasi lain"

  private const val PREFS_NAME = "focus_lock_native"
  private const val KEY_BLOCKED_PACKAGES = "blocked_packages"
  private const val KEY_USAGE_ACCESS_SEEN = "usage_access_seen"
  private const val KEY_OVERLAY_SEEN = "overlay_seen"

  /**
   * Dinyalakan `FocusGuardService` selama penjaga hidup. Disimpan di memori,
   * bukan di prefs, karena setelah proses mati penjaganya memang ikut mati:
   * flag tersimpan akan berbohong tepat di kasus yang paling perlu jujur.
   */
  @Volatile
  private var guardRunning = false

  /**
   * Dinyalakan `MainActivity` selama Activity hidup. Dipakai penjaga untuk tahu
   * kapan sesi baca benar-benar berakhir (D-AD-5): begitu Activity mati, tidak
   * ada lagi sesi yang perlu dijaga.
   */
  @Volatile
  private var hostAlive = false

  fun authStatus(context: Context): String {
    if (Build.VERSION.SDK_INT < MIN_SUPPORTED_SDK) return UNSUPPORTED

    val usageAccess = hasUsageAccess(context)
    val overlay = hasOverlay(context)
    if (usageAccess && overlay) {
      rememberGranted(context)
      return APPROVED
    }

    // "Pernah diberikan lalu dicabut" hanya bisa dibedakan dari "belum pernah
    // diberikan" kalau pemberian sebelumnya diingat: `canDrawOverlays` dan
    // AppOps sama-sama mengembalikan nilai yang sama untuk kedua keadaan itu.
    val usageAccessRevoked = !usageAccess &&
      (hasSeen(context, KEY_USAGE_ACCESS_SEEN) ||
        isExplicitlyDenied(context, AppOpsManager.OPSTR_GET_USAGE_STATS))
    val overlayRevoked = !overlay &&
      (hasSeen(context, KEY_OVERLAY_SEEN) ||
        isExplicitlyDenied(context, AppOpsManager.OPSTR_SYSTEM_ALERT_WINDOW))
    if (usageAccessRevoked || overlayRevoked) return DENIED

    return NOT_DETERMINED
  }

  fun hasUsageAccess(context: Context): Boolean =
    appOpsMode(context, AppOpsManager.OPSTR_GET_USAGE_STATS) == AppOpsManager.MODE_ALLOWED

  fun hasOverlay(context: Context): Boolean = Settings.canDrawOverlays(context)

  /**
   * Nama izin yang belum aktif, memakai sebutan yang sama dengan layar
   * Pengaturan Android (`ACCESS_USAGE_LABEL` / `OVERLAY_LABEL`). Dipakai pesan
   * penolakan supaya user langsung tahu layar mana yang harus dibuka, bukan
   * hanya tahu bahwa "izin belum lengkap".
   */
  fun missingPermissions(context: Context): List<String> {
    val missing = mutableListOf<String>()
    if (!hasUsageAccess(context)) missing.add(ACCESS_USAGE_LABEL)
    if (!hasOverlay(context)) missing.add(OVERLAY_LABEL)
    return missing
  }

  /** Daftar package yang tersimpan, apa pun state penjaganya. */
  fun blockedPackages(context: Context): List<String> =
    prefs(context).getStringSet(KEY_BLOCKED_PACKAGES, emptySet()).orEmpty().toList()

  /**
   * Menyimpan daftar package yang dikunci. Yang menggambar overlay adalah
   * `FocusGuardService`, dan itu dinyalakan `FocusLockChannel` setelah daftar
   * ini tersimpan — di sini hanya state-nya yang diubah.
   */
  fun applyShield(context: Context, packages: List<String>): Boolean {
    if (authStatus(context) != APPROVED) return false

    prefs(context).edit().putStringSet(KEY_BLOCKED_PACKAGES, packages.toSet()).apply()
    return true
  }

  /**
   * Menghapus daftar package yang dikunci. Pelepasan overlay dan pematian
   * penjaganya dilakukan `FocusLockChannel`, bukan di sini: manager ini tidak
   * menyentuh UI sama sekali.
   */
  fun clearShield(context: Context): Boolean {
    prefs(context).edit().remove(KEY_BLOCKED_PACKAGES).apply()
    return true
  }

  fun status(context: Context): Map<String, Any> {
    val running = guardRunning
    return mapOf(
      "isShieldActive" to running,
      "isSelectionValid" to (running && blockedPackages(context).isNotEmpty()),
      "authStatus" to authStatus(context),
    )
  }

  /** Dipanggil `FocusGuardService` saat hidup dan saat mati. */
  fun setGuardRunning(running: Boolean) {
    guardRunning = running
  }

  /** Dipanggil `MainActivity` dari `onCreate` dan `onDestroy`. */
  fun setHostAlive(alive: Boolean) {
    hostAlive = alive
  }

  fun isHostAlive(): Boolean = hostAlive

  private fun appOpsMode(context: Context, op: String): Int {
    val appOps = context.getSystemService(Context.APP_OPS_SERVICE) as AppOpsManager
    return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
      appOps.unsafeCheckOpNoThrow(op, Process.myUid(), context.packageName)
    } else {
      @Suppress("DEPRECATION")
      appOps.checkOpNoThrow(op, Process.myUid(), context.packageName)
    }
  }

  private fun isExplicitlyDenied(context: Context, op: String): Boolean {
    val mode = appOpsMode(context, op)
    return mode == AppOpsManager.MODE_IGNORED || mode == AppOpsManager.MODE_ERRORED
  }

  private fun hasSeen(context: Context, key: String): Boolean =
    prefs(context).getBoolean(key, false)

  private fun rememberGranted(context: Context) {
    prefs(context)
      .edit()
      .putBoolean(KEY_USAGE_ACCESS_SEEN, true)
      .putBoolean(KEY_OVERLAY_SEEN, true)
      .apply()
  }

  private fun prefs(context: Context): SharedPreferences =
    context.applicationContext.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
}
